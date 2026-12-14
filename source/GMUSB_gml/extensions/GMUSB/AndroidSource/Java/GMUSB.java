package ${YYAndroidPackageName};

import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.hardware.usb.UsbConfiguration;
import android.hardware.usb.UsbConstants;
import android.hardware.usb.UsbDevice;
import android.hardware.usb.UsbDeviceConnection;
import android.hardware.usb.UsbEndpoint;
import android.hardware.usb.UsbInterface;
import android.hardware.usb.UsbManager;
import android.hardware.usb.UsbRequest;
import android.os.Build;
import android.os.SystemClock;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * GMUSB for Android: raw USB devices through the USB host API (android.hardware.usb).
 *
 * Paths are UsbDevice.getDeviceName(), e.g. "/dev/bus/usb/001/004". The player allows each device once
 * (usb_request_access: one system dialog per device); until then a device is listed with has_access false and
 * opening it gives AccessDenied. A device filter in the game's manifest (USB_DEVICE_ATTACHED) can make that permanent.
 *
 * Transfers: synchronous ones are UsbDeviceConnection.controlTransfer / bulkTransfer with the timeout. Asynchronous
 * bulk / interrupt transfers are UsbRequests (Android 8+; true cancel), reaped by one thread per open device;
 * asynchronous control transfers (and bulk / interrupt before Android 8) run as synchronous transfers on a worker
 * thread. Android reports a failed transfer as -1 without a reason: GMUSB calls it Timeout when it took the whole
 * timeout, else IoFailed.
 *
 * Threads: every usb_* entry point runs on the runner thread. Broadcasts (permission, attach, detach) arrive on the
 * main thread. Callbacks go through GMFunction.call, which is thread-safe and delivers them on a later frame.
 */
public class GMUSB extends GMUSBInternal {

    private static final String VERSION = "GMUSB 1.0.0 (Android USB host)";

    // UsbError
    private static final int OK = 0;
    private static final int INVALID_HANDLE = -1;
    private static final int INVALID_ARGUMENT = -2;
    private static final int NOT_FOUND = -3;
    private static final int ACCESS_DENIED = -4;
    private static final int OPEN_FAILED = -5;
    private static final int IO_FAILED = -6;
    private static final int DISCONNECTED = -7;
    private static final int UNSUPPORTED = -8;
    private static final int BUSY = -9;
    private static final int TIMEOUT = -10;
    private static final int CANCELLED = -13;
    private static final int NO_ACTIVITY = -100;

    private static final int CONTROL_TIMEOUT_MS = 1000;
    private static final int CANCEL_GRACE_MS = 1000;   // a cancelled UsbRequest that never comes back is reported anyway

    // ---------------------------------------------------------------------------------------------------------------
    // State
    // ---------------------------------------------------------------------------------------------------------------

    private final Object initLock = new Object();
    private Context appContext = null;            // guarded by initLock
    private String permissionAction = null;       // guarded by initLock
    private boolean receiversRegistered = false;  // guarded by initLock

    private volatile GMFunction watchCallback = null;
    private final Object accessLock = new Object();
    private AccessRequest access = null;          // the one request waiting for the player, guarded by accessLock

    private final Map<Integer, Dev> handles = new ConcurrentHashMap<>();
    private final AtomicInteger nextHandle = new AtomicInteger(1);
    private final Map<Integer, Pending> pending = new ConcurrentHashMap<>();
    private final AtomicInteger nextTransfer = new AtomicInteger(1);
    private final ExecutorService workers = Executors.newCachedThreadPool();
    private final ScheduledExecutorService timers = Executors.newSingleThreadScheduledExecutor();

    private final Object errorLock = new Object();
    private String lastError = "";

    /** usb_request_access waiting for the player: asks for each device in turn, then calls back once. */
    private static final class AccessRequest {
        final GMFunction callback;
        final int vendorId, productId, classCode;
        final ArrayDeque<UsbDevice> remaining = new ArrayDeque<>();
        UsbDevice current = null;

        AccessRequest(GMFunction callback, int vendorId, int productId, int classCode) {
            this.callback = callback;
            this.vendorId = vendorId;
            this.productId = productId;
            this.classCode = classCode;
        }
    }

    /** One open device. It stays in `handles` (valid) until usb_close, even after it was unplugged. */
    private final class Dev {
        final int handle;
        final UsbDevice device;
        final UsbDeviceConnection connection;
        final GMFunction callback;
        final Map<Integer, UsbInterface> claimed = new HashMap<>();   // interface number -> its current setting
        volatile boolean gone = false;
        volatile boolean closed = false;
        volatile int lastTransferred = 0;
        boolean force = true;           // claimInterface(force): take the interface from a kernel driver
        int langid = -1;
        Thread reaper = null;           // reaps this device's UsbRequests (Android 8+), started on first use

        Dev(int handle, UsbDevice device, UsbDeviceConnection connection, GMFunction callback) {
            this.handle = handle;
            this.device = device;
            this.connection = connection;
            this.callback = callback;
        }

        void post(UsbEvent e) {
            if (!closed) callback.call(e);
        }
    }

    /** One asynchronous transfer. Finished exactly once (finish()). */
    private final class Pending {
        final int id;
        final int handle;
        final UsbTransferType type;
        final int endpoint, offset, requested;
        final boolean in;
        final ByteBuffer user;          // the game's buffer
        final GMFunction callback;
        UsbRequest request;             // bulk / interrupt on Android 8+
        ByteBuffer staging;             // what the UsbRequest reads into / sends from
        ScheduledFuture<?> timer;
        volatile boolean timedOut = false;
        volatile boolean cancelled = false;
        private boolean finished = false;

        Pending(int id, int handle, UsbTransferType type, int endpoint, int offset, int requested, boolean in,
                ByteBuffer user, GMFunction callback) {
            this.id = id;
            this.handle = handle;
            this.type = type;
            this.endpoint = endpoint;
            this.offset = offset;
            this.requested = requested;
            this.in = in;
            this.user = user;
            this.callback = callback;
        }

        /** Copies IN bytes to the game's buffer and answers the callback, once. */
        void finish(int error, String message, byte[] data, int length) {
            synchronized (this) {
                if (finished) return;
                finished = true;
            }
            if (timer != null) timer.cancel(false);
            pending.remove(id);
            if (in && data != null && length > 0) writeSpan(user, offset, data, Math.min(length, requested));
            callback.call(new UsbTransferResult(id, handle, type, endpoint, error, safe(message), Math.max(0, length),
                    offset, requested));
            callback.release();
        }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Helpers
    // ---------------------------------------------------------------------------------------------------------------

    private int fail(int error, String message) {
        synchronized (errorLock) {
            lastError = message;
        }
        return error;
    }

    private static String safe(String s) {
        return s == null ? "" : s;
    }

    private static UsbEvent event(UsbEventType type, int handle, int error, String message, UsbDeviceInfo device) {
        return new UsbEvent(type, handle, error, safe(message), Optional.ofNullable(device));
    }

    /** Registers the broadcast receivers once. Returns false when there is no activity yet. */
    private boolean ensureInit() {
        synchronized (initLock) {
            if (receiversRegistered) return true;
            Activity activity = RunnerActivity.CurrentActivity;
            if (activity == null) {
                fail(NO_ACTIVITY, "the game activity is not available yet");
                return false;
            }
            appContext = activity.getApplicationContext();
            permissionAction = appContext.getPackageName() + ".GMUSB_USB_PERMISSION";
            IntentFilter permissionFilter = new IntentFilter(permissionAction);
            IntentFilter usbFilter = new IntentFilter();
            usbFilter.addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED);
            usbFilter.addAction(UsbManager.ACTION_USB_DEVICE_DETACHED);
            try {
                if (Build.VERSION.SDK_INT >= 33) {
                    // our own permission broadcast: not exported; attach / detach are protected system broadcasts,
                    // which reach a not-exported receiver too
                    appContext.registerReceiver(permissionReceiver, permissionFilter, Context.RECEIVER_NOT_EXPORTED);
                    appContext.registerReceiver(usbReceiver, usbFilter, Context.RECEIVER_NOT_EXPORTED);
                } else {
                    appContext.registerReceiver(permissionReceiver, permissionFilter);
                    appContext.registerReceiver(usbReceiver, usbFilter);
                }
            } catch (Exception e) {
                fail(IO_FAILED, "could not register the USB receivers: " + e);
                return false;
            }
            receiversRegistered = true;
            return true;
        }
    }

    private UsbManager usbManager() {
        Context ctx;
        synchronized (initLock) {
            ctx = appContext;
        }
        return ctx == null ? null : (UsbManager) ctx.getSystemService(Context.USB_SERVICE);
    }

    private static boolean hasPermission(UsbManager m, UsbDevice d) {
        try {
            return m != null && d != null && m.hasPermission(d);
        } catch (Exception e) {
            return false;
        }
    }

    private boolean present(UsbDevice device) {
        UsbManager m = usbManager();
        try {
            return m != null && m.getDeviceList().containsKey(device.getDeviceName());
        } catch (Exception e) {
            return true;
        }
    }

    /** "/dev/bus/usb/001/004" -> {1, 4}; {-1, -1} when it has another form. */
    private static int[] busAddress(String name) {
        try {
            String[] parts = name.split("/");
            int n = parts.length;
            return new int[] { Integer.parseInt(parts[n - 2]), Integer.parseInt(parts[n - 1]) };
        } catch (Exception e) {
            return new int[] { -1, -1 };
        }
    }

    /** "1.10" (UsbDevice.getVersion, the BCD written out) -> 0x0110. */
    private static int releaseNumber(UsbDevice d) {
        if (Build.VERSION.SDK_INT < 23) return 0;
        try {
            String v = d.getVersion();
            if (v == null) return 0;
            String[] parts = v.split("\\.");
            int major = Integer.parseInt(parts[0], 16);
            int minor = parts.length > 1 ? Integer.parseInt((parts[1] + "00").substring(0, 2), 16) : 0;
            return ((major & 0xFF) << 8) | (minor & 0xFF);
        } catch (Exception e) {
            return 0;
        }
    }

    private static UsbTransferType transferType(int attributes) {
        switch (attributes & 3) {
            case 0: return UsbTransferType.Control;
            case 1: return UsbTransferType.Isochronous;
            case 2: return UsbTransferType.Bulk;
            default: return UsbTransferType.Interrupt;
        }
    }

    private static UsbInterfaceInfo describeInterface(UsbInterface i) {
        List<UsbEndpointInfo> eps = new ArrayList<>();
        for (int e = 0; e < i.getEndpointCount(); e++) {
            UsbEndpoint ep = i.getEndpoint(e);
            int addr = ep.getAddress() & 0xFF;
            eps.add(new UsbEndpointInfo(addr, addr & 0x0F, (addr & 0x80) != 0, transferType(ep.getAttributes()),
                    ep.getMaxPacketSize(), ep.getInterval()));
        }
        String name = "";
        if (Build.VERSION.SDK_INT >= 21) name = safe(i.getName());
        return new UsbInterfaceInfo(i.getId(), Build.VERSION.SDK_INT >= 21 ? i.getAlternateSetting() : 0,
                i.getInterfaceClass(), i.getInterfaceSubclass(), i.getInterfaceProtocol(), name, eps);
    }

    /** Everything the USB host API knows about a device; conn (when open) adds bcdUSB, EP0 size, active config. */
    private UsbDeviceInfo describe(UsbManager m, UsbDevice d, UsbDeviceConnection conn, boolean withStrings) {
        boolean allowed = hasPermission(m, d);
        String serial = "", manufacturer = "", product = "";
        if (withStrings || conn != null) {
            // Android 10+ throws SecurityException for these until the player allowed the device
            try { serial = safe(d.getSerialNumber()); } catch (Exception ignored) { }
            try { manufacturer = safe(d.getManufacturerName()); } catch (Exception ignored) { }
            try { product = safe(d.getProductName()); } catch (Exception ignored) { }
        }
        List<UsbConfigurationInfo> configs = new ArrayList<>();
        if (Build.VERSION.SDK_INT >= 21) {
            for (int c = 0; c < d.getConfigurationCount(); c++) {
                UsbConfiguration cfg = d.getConfiguration(c);
                List<UsbInterfaceInfo> itfs = new ArrayList<>();
                for (int k = 0; k < cfg.getInterfaceCount(); k++) itfs.add(describeInterface(cfg.getInterface(k)));
                int attrs = 0x80 | (cfg.isSelfPowered() ? 0x40 : 0) | (cfg.isRemoteWakeup() ? 0x20 : 0);
                configs.add(new UsbConfigurationInfo(cfg.getId(), safe(cfg.getName()), attrs, cfg.getMaxPower(), itfs));
            }
        } else {
            List<UsbInterfaceInfo> itfs = new ArrayList<>();
            for (int k = 0; k < d.getInterfaceCount(); k++) itfs.add(describeInterface(d.getInterface(k)));
            configs.add(new UsbConfigurationInfo(1, "", 0x80, 0, itfs));
        }
        int usbVersion = 0, ep0 = 0, active = 0;
        if (conn != null) {
            byte[] raw = null;
            try { raw = conn.getRawDescriptors(); } catch (Exception ignored) { }
            if (raw != null && raw.length >= 18 && raw[1] == 1) {
                usbVersion = (raw[2] & 0xFF) | ((raw[3] & 0xFF) << 8);
                ep0 = raw[7] & 0xFF;
            }
            byte[] b = new byte[1];
            if (conn.controlTransfer(0x80, 0x08, 0, 0, b, 1, CONTROL_TIMEOUT_MS) == 1) active = b[0] & 0xFF;
        }
        int[] ba = busAddress(d.getDeviceName());
        return new UsbDeviceInfo(d.getDeviceName(), d.getVendorId() & 0xFFFF, d.getProductId() & 0xFFFF,
                d.getDeviceClass(), d.getDeviceSubclass(), d.getDeviceProtocol(), usbVersion, releaseNumber(d),
                manufacturer, product, serial, ba[0], ba[1], UsbSpeed.Unknown, ep0, active, configs, allowed);
    }

    private static boolean matches(UsbDevice d, int vendorId, int productId, int classCode) {
        if (vendorId != 0 && (d.getVendorId() & 0xFFFF) != vendorId) return false;
        if (productId != 0 && (d.getProductId() & 0xFFFF) != productId) return false;
        if (classCode < 0 || d.getDeviceClass() == classCode) return true;
        for (int k = 0; k < d.getInterfaceCount(); k++) if (d.getInterface(k).getInterfaceClass() == classCode) return true;
        return false;
    }

    private List<UsbDevice> devices(int vendorId, int productId, int classCode) {
        List<UsbDevice> out = new ArrayList<>();
        UsbManager m = usbManager();
        if (m == null) return out;
        Map<String, UsbDevice> list;
        try {
            list = m.getDeviceList();
        } catch (Exception e) {
            fail(IO_FAILED, "UsbManager.getDeviceList failed: " + e);
            return out;
        }
        List<String> names = new ArrayList<>(list.keySet());
        Collections.sort(names);
        for (String name : names) {
            UsbDevice d = list.get(name);
            if (d != null && matches(d, vendorId, productId, classCode)) out.add(d);
        }
        return out;
    }

    private List<UsbDeviceInfo> collect(int vendorId, int productId, int classCode, boolean withStrings) {
        List<UsbDeviceInfo> out = new ArrayList<>();
        UsbManager m = usbManager();
        for (UsbDevice d : devices(vendorId, productId, classCode)) out.add(describe(m, d, null, withStrings));
        return out;
    }

    private Dev getDev(int handle, String fn) {
        Dev d = handles.get(handle);
        if (d == null) fail(INVALID_HANDLE, fn + ": invalid handle " + handle);
        return d;
    }

    private boolean checkSpan(String fn, ByteBuffer data, int offset, int length) {
        if (data == null || offset < 0 || length < 0 || (long) offset + length > data.capacity()) {
            fail(INVALID_ARGUMENT, fn + ": offset " + offset + " + length " + length + " is outside the buffer ("
                    + (data == null ? 0 : data.capacity()) + " bytes)");
            return false;
        }
        return true;
    }

    private static byte[] readSpan(ByteBuffer buffer, int offset, int length) {
        byte[] bytes = new byte[length];
        ByteBuffer view = buffer.duplicate();
        view.clear();
        view.position(offset);
        view.get(bytes, 0, length);
        return bytes;
    }

    private static void writeSpan(ByteBuffer buffer, int offset, byte[] bytes, int n) {
        ByteBuffer view = buffer.duplicate();
        view.clear();
        view.position(offset);
        view.put(bytes, 0, n);
    }

    /** The endpoint with this address among the claimed interfaces' current settings. */
    private static UsbEndpoint findEndpoint(Dev d, int address) {
        synchronized (d.claimed) {
            for (UsbInterface i : d.claimed.values())
                for (int e = 0; e < i.getEndpointCount(); e++)
                    if ((i.getEndpoint(e).getAddress() & 0xFF) == address) return i.getEndpoint(e);
        }
        return null;
    }

    private static UsbInterface findInterface(UsbDevice dev, int number, int alt) {
        for (int k = 0; k < dev.getInterfaceCount(); k++) {
            UsbInterface i = dev.getInterface(k);
            int a = Build.VERSION.SDK_INT >= 21 ? i.getAlternateSetting() : 0;
            if (i.getId() == number && a == alt) return i;
        }
        return null;
    }

    private void markGone(Dev d, String why) {
        if (d.gone) return;
        d.gone = true;
        fail(DISCONNECTED, why);
        d.post(event(UsbEventType.Closed, d.handle, DISCONNECTED, why, null));
    }

    /** A failed transfer: Android gives -1 with no reason. */
    private int transferError(Dev d, long startMs, int timeoutMs, String fn) {
        long took = SystemClock.elapsedRealtime() - startMs;
        if (!present(d.device)) {
            markGone(d, "the device was disconnected");
            return fail(DISCONNECTED, fn + ": the device was disconnected");
        }
        if (timeoutMs > 0 && took + 20 >= timeoutMs) return fail(TIMEOUT, fn + ": timed out after " + timeoutMs + " ms");
        return fail(IO_FAILED, fn + ": the transfer failed (stall, or the endpoint is not claimed)");
    }

    private int doControl(Dev d, int requestType, int request, int value, int index, byte[] data, int length,
                          int timeoutMs) {
        return d.connection.controlTransfer(requestType, request, value, index, length > 0 ? data : null, length,
                timeoutMs);
    }

    private String readString(Dev d, int index) {
        if (d.langid < 0) {
            byte[] b = new byte[255];
            int n = doControl(d, 0x80, 0x06, 0x0300, 0, b, 255, CONTROL_TIMEOUT_MS);
            d.langid = (n >= 4) ? ((b[2] & 0xFF) | ((b[3] & 0xFF) << 8)) : 0x0409;
        }
        byte[] b = new byte[255];
        int n = doControl(d, 0x80, 0x06, 0x0300 | index, d.langid, b, 255, CONTROL_TIMEOUT_MS);
        if (n < 2 || b[1] != 3) {
            fail(n < 0 ? IO_FAILED : NOT_FOUND, "usb_get_string_descriptor: string " + index + " could not be read");
            return null;
        }
        int len = Math.min(n, b[0] & 0xFF) & ~1;
        if (len <= 2) return "";
        return new String(b, 2, len - 2, StandardCharsets.UTF_16LE);
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Broadcast receivers (main thread)
    // ---------------------------------------------------------------------------------------------------------------

    private final BroadcastReceiver permissionReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            String action;
            synchronized (initLock) {
                action = permissionAction;
            }
            if (intent == null || action == null || !action.equals(intent.getAction())) return;
            continueAccess();   // granted or not: UsbManager.hasPermission tells at the end
        }
    };

    private final BroadcastReceiver usbReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (intent == null) return;
            String action = intent.getAction();
            UsbDevice device = intent.getParcelableExtra(UsbManager.EXTRA_DEVICE);
            if (device == null || action == null) return;
            boolean attached = UsbManager.ACTION_USB_DEVICE_ATTACHED.equals(action);
            boolean detached = UsbManager.ACTION_USB_DEVICE_DETACHED.equals(action);
            if (!attached && !detached) return;
            String name = device.getDeviceName();
            boolean askedThis = false;
            if (detached) {
                // its open handles get Closed first, then the watch callback gets DeviceRemoved
                for (Dev d : new ArrayList<>(handles.values()))
                    if (d.device.getDeviceName().equals(name)) markGone(d, "device " + name + " was unplugged");
                synchronized (accessLock) {
                    if (access != null && access.current != null && access.current.getDeviceName().equals(name)) {
                        access.current = null;   // its permission answer may never come
                        askedThis = true;
                    }
                }
            }
            GMFunction cb = watchCallback;
            if (cb != null) {
                UsbEventType type = attached ? UsbEventType.DeviceAdded : UsbEventType.DeviceRemoved;
                cb.call(event(type, 0, OK, "", describe(usbManager(), device, null, attached)));
            }
            if (askedThis) continueAccess();
        }
    };

    /** Asks for the next device of the waiting usb_request_access, or answers it once every device was asked. */
    private void continueAccess() {
        for (int guard = 0; guard < 256; guard++) {
            AccessRequest done = null;
            UsbDevice ask = null;
            synchronized (accessLock) {
                AccessRequest r = access;
                if (r == null) return;
                UsbManager m = usbManager();
                while (ask == null && !r.remaining.isEmpty()) {
                    UsbDevice d = r.remaining.pollFirst();
                    if (d != null && present(d) && !hasPermission(m, d)) ask = d;
                }
                r.current = ask;
                if (ask == null) {
                    done = r;
                    access = null;
                }
            }
            if (done != null) {
                finishAccess(done);
                return;
            }
            if (requestPermission(ask)) return;   // the answer comes as a broadcast
        }
    }

    private boolean requestPermission(UsbDevice device) {
        try {
            Context ctx;
            String action;
            synchronized (initLock) {
                ctx = appContext;
                action = permissionAction;
            }
            Intent intent = new Intent(action);
            intent.setPackage(ctx.getPackageName());
            // FLAG_MUTABLE: the system must add EXTRA_DEVICE and EXTRA_PERMISSION_GRANTED to this intent
            int flags = PendingIntent.FLAG_UPDATE_CURRENT;
            if (Build.VERSION.SDK_INT >= 31) flags |= PendingIntent.FLAG_MUTABLE;
            PendingIntent pi = PendingIntent.getBroadcast(ctx, device.getDeviceName().hashCode(), intent, flags);
            usbManager().requestPermission(device, pi);
            return true;
        } catch (Exception e) {
            fail(IO_FAILED, "permission request failed: " + e);
            return false;
        }
    }

    private void finishAccess(AccessRequest r) {
        List<UsbDeviceInfo> list = collect(r.vendorId, r.productId, r.classCode, true);
        boolean any = false;
        for (UsbDeviceInfo i : list) if (i.has_access()) any = true;
        if (list.isEmpty()) {
            String message = "no USB device matches (it was unplugged?)";
            fail(NOT_FOUND, message);
            r.callback.call(new UsbAccessResult(false, NOT_FOUND, message, list));
        } else if (any) {
            r.callback.call(new UsbAccessResult(true, OK, "", list));
        } else {
            String message = "the player denied access";
            fail(ACCESS_DENIED, message);
            r.callback.call(new UsbAccessResult(false, ACCESS_DENIED, message, list));
        }
        r.callback.release();
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Lifecycle
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public void onDestroy() {
        usb_shutdown();
        synchronized (initLock) {
            if (receiversRegistered && appContext != null) {
                try { appContext.unregisterReceiver(permissionReceiver); } catch (Exception ignored) { }
                try { appContext.unregisterReceiver(usbReceiver); } catch (Exception ignored) { }
            }
            receiversRegistered = false;
        }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // General
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public String usb_get_version() {
        return VERSION;
    }

    @Override
    public String usb_last_error() {
        synchronized (errorLock) {
            return lastError;
        }
    }

    @Override
    public boolean usb_is_supported() {
        Activity activity = RunnerActivity.CurrentActivity;
        if (activity == null) return false;
        try {
            return activity.getPackageManager().hasSystemFeature(PackageManager.FEATURE_USB_HOST);
        } catch (Exception e) {
            return false;
        }
    }

    @Override
    public void usb_shutdown() {
        GMFunction w = watchCallback;
        watchCallback = null;
        if (w != null) w.release();
        AccessRequest r;
        synchronized (accessLock) {
            r = access;
            access = null;
        }
        if (r != null) r.callback.release();
        for (Dev d : new ArrayList<>(handles.values())) closeDev(d);
        handles.clear();
        for (Pending p : new ArrayList<>(pending.values()))
            p.finish(CANCELLED, "usb_shutdown cancelled the transfer", null, 0);
    }

    @Override
    public int usb_get_open_count() {
        return handles.size();
    }

    @Override
    public int usb_get_pending_count() {
        return pending.size();
    }

    @Override
    public int usb_set_log_level(int level) {
        if (level < 0 || level > 4) return fail(INVALID_ARGUMENT, "usb_set_log_level: level must be 0-4");
        return OK;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Finding devices
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public List<UsbDeviceInfo> usb_enumerate(int vendor_id, int product_id, boolean with_strings) {
        if (vendor_id < 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF) {
            fail(INVALID_ARGUMENT, "usb_enumerate: vendor_id / product_id must be 0-65535");
            return new ArrayList<>();
        }
        if (!ensureInit()) return new ArrayList<>();
        return collect(vendor_id, product_id, -1, with_strings);
    }

    @Override
    public int usb_watch(GMFunction callback, int interval_ms) {
        if (interval_ms != 0 && (interval_ms < 100 || interval_ms > 10000)) {
            callback.release();
            return fail(INVALID_ARGUMENT, "usb_watch: interval_ms must be 100-10000 (0 = 500)");
        }
        if (!ensureInit()) {
            callback.release();
            return NO_ACTIVITY;
        }
        GMFunction old = watchCallback;
        watchCallback = callback;
        if (old != null) old.release();
        return OK;
    }

    @Override
    public int usb_unwatch() {
        GMFunction old = watchCallback;
        watchCallback = null;
        if (old != null) old.release();
        return OK;
    }

    @Override
    public int usb_request_access(int vendor_id, int product_id, int class_code, GMFunction callback) {
        if (!ensureInit()) {
            callback.call(new UsbAccessResult(false, NO_ACTIVITY, usb_last_error(), new ArrayList<>()));
            callback.release();
            return NO_ACTIVITY;
        }
        AccessRequest r = new AccessRequest(callback, vendor_id, product_id, class_code);
        synchronized (accessLock) {
            if (access != null) {
                String message = "usb_request_access: a request is already waiting for the player";
                fail(BUSY, message);
                callback.call(new UsbAccessResult(false, BUSY, message, new ArrayList<>()));
                callback.release();
                return BUSY;
            }
            r.remaining.addAll(devices(vendor_id, product_id, class_code));
            access = r;
        }
        continueAccess();
        return OK;
    }

    @Override
    public boolean usb_has_access(String path) {
        if (path == null || path.isEmpty() || !ensureInit()) return false;
        UsbManager m = usbManager();
        try {
            UsbDevice d = m.getDeviceList().get(path);
            return hasPermission(m, d);
        } catch (Exception e) {
            return false;
        }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Opening and closing
    // ---------------------------------------------------------------------------------------------------------------

    private int openDevice(UsbDevice d, GMFunction callback, String fn) {
        UsbManager m = usbManager();
        if (!hasPermission(m, d)) {
            callback.release();
            return fail(ACCESS_DENIED, fn + ": the player has not allowed " + d.getDeviceName() + " (usb_request_access)");
        }
        UsbDeviceConnection conn;
        try {
            conn = m.openDevice(d);
        } catch (Exception e) {
            conn = null;
        }
        if (conn == null) {
            callback.release();
            return fail(OPEN_FAILED, fn + ": UsbManager.openDevice failed for " + d.getDeviceName());
        }
        Dev dev = new Dev(nextHandle.getAndIncrement(), d, conn, callback);
        handles.put(dev.handle, dev);
        dev.post(event(UsbEventType.Opened, dev.handle, OK, "", describe(m, d, conn, true)));
        return dev.handle;
    }

    @Override
    public int usb_open(int vendor_id, int product_id, String serial_number, GMFunction callback) {
        if (vendor_id < 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF) {
            callback.release();
            return fail(INVALID_ARGUMENT, "usb_open: vendor_id / product_id must be 0-65535");
        }
        if (!ensureInit()) {
            callback.release();
            return NO_ACTIVITY;
        }
        UsbManager m = usbManager();
        UsbDevice found = null;
        boolean denied = false;
        for (UsbDevice d : devices(vendor_id, product_id, -1)) {
            if (!hasPermission(m, d)) {
                denied = true;
                continue;
            }
            if (serial_number != null && !serial_number.isEmpty()) {
                String s = "";
                try { s = safe(d.getSerialNumber()); } catch (Exception ignored) { }
                if (!serial_number.equals(s)) continue;
            }
            found = d;
            break;
        }
        if (found == null) {
            callback.release();
            if (denied) return fail(ACCESS_DENIED, "usb_open: the player has not allowed the device (usb_request_access)");
            return fail(NOT_FOUND, String.format("usb_open: no device %04X:%04X%s", vendor_id, product_id,
                    (serial_number == null || serial_number.isEmpty()) ? "" : " with serial " + serial_number));
        }
        return openDevice(found, callback, "usb_open");
    }

    @Override
    public int usb_open_path(String path, GMFunction callback) {
        if (path == null || path.isEmpty()) {
            callback.release();
            return fail(INVALID_ARGUMENT, "usb_open_path: empty path");
        }
        if (!ensureInit()) {
            callback.release();
            return NO_ACTIVITY;
        }
        UsbDevice d = null;
        try {
            d = usbManager().getDeviceList().get(path);
        } catch (Exception ignored) { }
        if (d == null) {
            callback.release();
            return fail(NOT_FOUND, "usb_open_path: no device at " + path);
        }
        return openDevice(d, callback, "usb_open_path");
    }

    private void closeDev(Dev d) {
        d.closed = true;
        for (Pending p : new ArrayList<>(pending.values())) {
            if (p.handle != d.handle) continue;
            p.cancelled = true;
            if (p.request != null) {
                try { p.request.cancel(); } catch (Exception ignored) { }
            }
        }
        // what the device did not hand back is answered now: the connection is going away
        for (Pending p : new ArrayList<>(pending.values()))
            if (p.handle == d.handle) p.finish(CANCELLED, "usb_close cancelled the transfer", null, 0);
        synchronized (d.claimed) {
            for (UsbInterface i : d.claimed.values()) {
                try { d.connection.releaseInterface(i); } catch (Exception ignored) { }
            }
            d.claimed.clear();
        }
        try { d.connection.close(); } catch (Exception ignored) { }
        Thread t = d.reaper;
        if (t != null && t != Thread.currentThread()) {
            try { t.join(500); } catch (InterruptedException ignored) { Thread.currentThread().interrupt(); }
        }
        d.callback.release();
    }

    @Override
    public int usb_close(int handle) {
        Dev d = handles.remove(handle);
        if (d == null) return fail(INVALID_HANDLE, "usb_close: invalid handle " + handle);
        closeDev(d);
        return OK;
    }

    @Override
    public boolean usb_is_open(int handle) {
        Dev d = handles.get(handle);
        return d != null && !d.gone;
    }

    @Override
    public Optional<UsbDeviceInfo> usb_get_device_info(int handle) {
        Dev d = getDev(handle, "usb_get_device_info");
        if (d == null) return Optional.empty();
        return Optional.of(describe(usbManager(), d.device, d.gone ? null : d.connection, true));
    }

    @Override
    public String usb_get_string_descriptor(int handle, int index) {
        Dev d = getDev(handle, "usb_get_string_descriptor");
        if (d == null) return "";
        if (index <= 0 || index > 255) {
            fail(INVALID_ARGUMENT, "usb_get_string_descriptor: index must be 1-255");
            return "";
        }
        String s = readString(d, index);
        return s == null ? "" : s;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Configurations and interfaces
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public int usb_get_configuration(int handle) {
        Dev d = getDev(handle, "usb_get_configuration");
        if (d == null) return INVALID_HANDLE;
        byte[] b = new byte[1];
        long t0 = SystemClock.elapsedRealtime();
        int n = doControl(d, 0x80, 0x08, 0, 0, b, 1, CONTROL_TIMEOUT_MS);
        return n == 1 ? (b[0] & 0xFF) : transferError(d, t0, CONTROL_TIMEOUT_MS, "usb_get_configuration");
    }

    @Override
    public int usb_set_configuration(int handle, int value) {
        Dev d = getDev(handle, "usb_set_configuration");
        if (d == null) return INVALID_HANDLE;
        if (Build.VERSION.SDK_INT < 21) return fail(UNSUPPORTED, "usb_set_configuration: needs Android 5");
        for (int c = 0; c < d.device.getConfigurationCount(); c++) {
            UsbConfiguration cfg = d.device.getConfiguration(c);
            if (cfg.getId() == value) {
                return d.connection.setConfiguration(cfg) ? OK
                        : fail(BUSY, "usb_set_configuration: refused (release the claimed interfaces first)");
            }
        }
        return fail(NOT_FOUND, "usb_set_configuration: the device has no configuration " + value);
    }

    @Override
    public int usb_claim_interface(int handle, int interface_number) {
        Dev d = getDev(handle, "usb_claim_interface");
        if (d == null) return INVALID_HANDLE;
        UsbInterface i = findInterface(d.device, interface_number, 0);
        if (i == null) return fail(NOT_FOUND, "usb_claim_interface: the device has no interface " + interface_number);
        if (!d.connection.claimInterface(i, d.force))
            return fail(BUSY, "usb_claim_interface: interface " + interface_number + " is held by another app or driver");
        synchronized (d.claimed) {
            d.claimed.put(interface_number, i);
        }
        return OK;
    }

    @Override
    public int usb_release_interface(int handle, int interface_number) {
        Dev d = getDev(handle, "usb_release_interface");
        if (d == null) return INVALID_HANDLE;
        UsbInterface i;
        synchronized (d.claimed) {
            i = d.claimed.remove(interface_number);
        }
        if (i == null) return fail(NOT_FOUND, "usb_release_interface: interface " + interface_number + " is not claimed");
        d.connection.releaseInterface(i);
        return OK;
    }

    @Override
    public int usb_set_interface_alt_setting(int handle, int interface_number, int alternate_setting) {
        Dev d = getDev(handle, "usb_set_interface_alt_setting");
        if (d == null) return INVALID_HANDLE;
        if (Build.VERSION.SDK_INT < 21) return fail(UNSUPPORTED, "usb_set_interface_alt_setting: needs Android 5");
        UsbInterface i = findInterface(d.device, interface_number, alternate_setting);
        if (i == null) return fail(NOT_FOUND, "usb_set_interface_alt_setting: no interface " + interface_number
                + " alt " + alternate_setting);
        synchronized (d.claimed) {
            if (!d.claimed.containsKey(interface_number))
                return fail(NOT_FOUND, "usb_set_interface_alt_setting: claim interface " + interface_number + " first");
            if (!d.connection.setInterface(i)) return fail(IO_FAILED, "usb_set_interface_alt_setting: refused");
            d.claimed.put(interface_number, i);
        }
        return OK;
    }

    @Override
    public boolean usb_kernel_driver_active(int handle, int interface_number) {
        getDev(handle, "usb_kernel_driver_active");
        return false;   // Android does not tell; usb_claim_interface takes the interface anyway (force)
    }

    @Override
    public int usb_detach_kernel_driver(int handle, int interface_number) {
        if (getDev(handle, "usb_detach_kernel_driver") == null) return INVALID_HANDLE;
        return fail(UNSUPPORTED, "usb_detach_kernel_driver: Android detaches on usb_claim_interface");
    }

    @Override
    public int usb_attach_kernel_driver(int handle, int interface_number) {
        if (getDev(handle, "usb_attach_kernel_driver") == null) return INVALID_HANDLE;
        return fail(UNSUPPORTED, "usb_attach_kernel_driver: Android re-attaches on usb_release_interface");
    }

    @Override
    public int usb_set_auto_detach_kernel_driver(int handle, boolean enable) {
        Dev d = getDev(handle, "usb_set_auto_detach_kernel_driver");
        if (d == null) return INVALID_HANDLE;
        d.force = enable;
        return OK;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Synchronous transfers
    // ---------------------------------------------------------------------------------------------------------------

    private boolean badControl(String fn, int request_type, int request, int value, int index, int length, int timeout) {
        if (request_type < 0 || request_type > 255 || request < 0 || request > 255 || value < 0 || value > 0xFFFF
                || index < 0 || index > 0xFFFF || length > 0xFFFF || timeout < 0) {
            fail(INVALID_ARGUMENT, fn + ": request_type / request must be 0-255, value / index / length 0-65535, "
                    + "timeout_ms >= 0");
            return true;
        }
        return false;
    }

    @Override
    public int usb_control_transfer(int handle, int request_type, int request, int value, int index, ByteBuffer buffer,
                                    int offset, int length, int timeout_ms) {
        String fn = "usb_control_transfer";
        Dev d = getDev(handle, fn);
        if (d == null) return INVALID_HANDLE;
        d.lastTransferred = 0;
        if (d.gone) return fail(DISCONNECTED, fn + ": the device was disconnected");
        if (!checkSpan(fn, buffer, offset, length)) return INVALID_ARGUMENT;
        if (badControl(fn, request_type, request, value, index, length, timeout_ms)) return INVALID_ARGUMENT;
        boolean in = (request_type & 0x80) != 0;
        byte[] data = in ? new byte[length] : readSpan(buffer, offset, length);
        long t0 = SystemClock.elapsedRealtime();
        int n = doControl(d, request_type, request, value, index, data, length, timeout_ms);
        if (n < 0) return transferError(d, t0, timeout_ms, fn);
        if (in && n > 0) writeSpan(buffer, offset, data, Math.min(n, length));
        d.lastTransferred = n;
        return n;
    }

    private int syncTransfer(String fn, int handle, int endpoint, ByteBuffer buffer, int offset, int length,
                             int timeout_ms) {
        Dev d = getDev(handle, fn);
        if (d == null) return INVALID_HANDLE;
        d.lastTransferred = 0;
        if (d.gone) return fail(DISCONNECTED, fn + ": the device was disconnected");
        if (!checkSpan(fn, buffer, offset, length)) return INVALID_ARGUMENT;
        if (timeout_ms < 0) return fail(INVALID_ARGUMENT, fn + ": timeout_ms must be >= 0");
        if (endpoint < 0 || endpoint > 255 || (endpoint & 0x0F) == 0)
            return fail(INVALID_ARGUMENT, fn + ": bad endpoint address " + endpoint);
        UsbEndpoint ep = findEndpoint(d, endpoint);
        if (ep == null) return fail(NOT_FOUND, fn + ": endpoint 0x" + Integer.toHexString(endpoint)
                + " is not in a claimed interface");
        boolean in = (endpoint & 0x80) != 0;
        byte[] data = in ? new byte[length] : readSpan(buffer, offset, length);
        long t0 = SystemClock.elapsedRealtime();
        int n = d.connection.bulkTransfer(ep, data, 0, length, timeout_ms);
        if (n < 0) return transferError(d, t0, timeout_ms, fn);
        if (in && n > 0) writeSpan(buffer, offset, data, Math.min(n, length));
        d.lastTransferred = n;
        return n;
    }

    @Override
    public int usb_bulk_transfer(int handle, int endpoint, ByteBuffer buffer, int offset, int length, int timeout_ms) {
        return syncTransfer("usb_bulk_transfer", handle, endpoint, buffer, offset, length, timeout_ms);
    }

    @Override
    public int usb_interrupt_transfer(int handle, int endpoint, ByteBuffer buffer, int offset, int length,
                                      int timeout_ms) {
        return syncTransfer("usb_interrupt_transfer", handle, endpoint, buffer, offset, length, timeout_ms);
    }

    @Override
    public int usb_get_last_transferred(int handle) {
        Dev d = getDev(handle, "usb_get_last_transferred");
        return d == null ? INVALID_HANDLE : d.lastTransferred;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Asynchronous transfers
    // ---------------------------------------------------------------------------------------------------------------

    /** A transfer that cannot start: its callback answers once, with transfer_id 0. */
    private int reject(GMFunction callback, int handle, UsbTransferType type, int endpoint, int offset, int length,
                       int error) {
        callback.call(new UsbTransferResult(0, handle, type, endpoint, error, usb_last_error(), 0, offset, length));
        callback.release();
        return error;
    }

    @Override
    public int usb_control_transfer_async(int handle, int request_type, int request, int value, int index,
                                          ByteBuffer buffer, int offset, int length, int timeout_ms,
                                          GMFunction callback) {
        String fn = "usb_control_transfer_async";
        UsbTransferType type = UsbTransferType.Control;
        Dev d = getDev(handle, fn);
        if (d == null) return reject(callback, handle, type, 0, offset, length, INVALID_HANDLE);
        if (d.gone) {
            fail(DISCONNECTED, fn + ": the device was disconnected");
            return reject(callback, handle, type, 0, offset, length, DISCONNECTED);
        }
        if (!checkSpan(fn, buffer, offset, length) || badControl(fn, request_type, request, value, index, length,
                timeout_ms))
            return reject(callback, handle, type, 0, offset, length, INVALID_ARGUMENT);
        boolean in = (request_type & 0x80) != 0;
        final byte[] data = in ? new byte[length] : readSpan(buffer, offset, length);
        final Pending p = new Pending(nextTransfer.getAndIncrement(), handle, type, 0, offset, length, in, buffer,
                callback);
        pending.put(p.id, p);
        workers.execute(() -> {
            long t0 = SystemClock.elapsedRealtime();
            int n = d.closed ? -1 : doControl(d, request_type, request, value, index, data, length, timeout_ms);
            if (p.cancelled) p.finish(CANCELLED, "the transfer was cancelled", null, 0);
            else if (n >= 0) p.finish(OK, "", data, n);
            else {
                int err = transferError(d, t0, timeout_ms, fn);
                p.finish(err, usb_last_error(), null, 0);
            }
        });
        return p.id;
    }

    /** Starts this device's reaper thread (Android 8+): it hands finished UsbRequests to their Pending. */
    private void ensureReaper(Dev d) {
        synchronized (d) {
            if (d.reaper != null) return;
            d.reaper = new Thread(() -> {
                while (!d.closed) {
                    UsbRequest r;
                    try {
                        r = d.connection.requestWait(100);
                    } catch (TimeoutException e) {
                        continue;
                    } catch (Exception e) {
                        if (d.closed) break;
                        try { Thread.sleep(10); } catch (InterruptedException ie) { break; }
                        continue;
                    }
                    if (r == null) continue;
                    Object o = r.getClientData();
                    if (o instanceof Pending) {
                        Pending p = (Pending) o;
                        int n = p.staging.position();
                        byte[] bytes = null;
                        if (p.in && n > 0) {
                            bytes = new byte[n];
                            ByteBuffer v = p.staging.duplicate();
                            v.flip();
                            v.get(bytes, 0, n);
                        }
                        if (p.timedOut) p.finish(TIMEOUT, "the transfer timed out", bytes, n);
                        else if (p.cancelled) p.finish(CANCELLED, "the transfer was cancelled", bytes, n);
                        else p.finish(OK, "", bytes, p.in ? n : p.requested);
                    }
                    r.close();
                }
            }, "GMUSB-reaper-" + d.handle);
            d.reaper.setDaemon(true);
            d.reaper.start();
        }
    }

    private int endpointAsync(String fn, UsbTransferType type, int handle, int endpoint, ByteBuffer buffer, int offset,
                              int length, int timeout_ms, GMFunction callback) {
        Dev d = getDev(handle, fn);
        if (d == null) return reject(callback, handle, type, endpoint, offset, length, INVALID_HANDLE);
        if (d.gone) {
            fail(DISCONNECTED, fn + ": the device was disconnected");
            return reject(callback, handle, type, endpoint, offset, length, DISCONNECTED);
        }
        if (!checkSpan(fn, buffer, offset, length)) return reject(callback, handle, type, endpoint, offset, length,
                INVALID_ARGUMENT);
        if (timeout_ms < 0 || endpoint < 0 || endpoint > 255 || (endpoint & 0x0F) == 0) {
            fail(INVALID_ARGUMENT, fn + ": bad endpoint address " + endpoint + " or timeout_ms < 0");
            return reject(callback, handle, type, endpoint, offset, length, INVALID_ARGUMENT);
        }
        UsbEndpoint ep = findEndpoint(d, endpoint);
        if (ep == null) {
            fail(NOT_FOUND, fn + ": endpoint 0x" + Integer.toHexString(endpoint) + " is not in a claimed interface");
            return reject(callback, handle, type, endpoint, offset, length, NOT_FOUND);
        }
        boolean in = (endpoint & 0x80) != 0;
        final Pending p = new Pending(nextTransfer.getAndIncrement(), handle, type, endpoint, offset, length, in,
                buffer, callback);
        if (Build.VERSION.SDK_INT >= 26) {
            UsbRequest r = new UsbRequest();
            if (!r.initialize(d.connection, ep)) {
                fail(IO_FAILED, fn + ": UsbRequest.initialize failed");
                return reject(callback, handle, type, endpoint, offset, length, IO_FAILED);
            }
            p.request = r;
            p.staging = ByteBuffer.allocateDirect(Math.max(1, length));
            if (!in) {
                p.staging.put(readSpan(buffer, offset, length));
                p.staging.flip();
            } else p.staging.limit(length);
            r.setClientData(p);
            pending.put(p.id, p);
            ensureReaper(d);
            if (!r.queue(p.staging)) {
                pending.remove(p.id);
                r.close();
                fail(IO_FAILED, fn + ": UsbRequest.queue failed");
                return reject(callback, handle, type, endpoint, offset, length, IO_FAILED);
            }
            if (timeout_ms > 0) {
                p.timer = timers.schedule(() -> {
                    p.timedOut = true;
                    try { r.cancel(); } catch (Exception ignored) { }
                    timers.schedule(() -> p.finish(TIMEOUT, "the transfer timed out", null, 0), CANCEL_GRACE_MS,
                            TimeUnit.MILLISECONDS);
                }, timeout_ms, TimeUnit.MILLISECONDS);
            }
            return p.id;
        }
        // Android 5-7: a synchronous transfer on a worker thread (usb_cancel_transfer cannot stop it early)
        final byte[] data = in ? new byte[length] : readSpan(buffer, offset, length);
        pending.put(p.id, p);
        workers.execute(() -> {
            long t0 = SystemClock.elapsedRealtime();
            int n = d.closed ? -1 : d.connection.bulkTransfer(ep, data, 0, length, timeout_ms);
            if (p.cancelled) p.finish(CANCELLED, "the transfer was cancelled", null, 0);
            else if (n >= 0) p.finish(OK, "", data, n);
            else {
                int err = transferError(d, t0, timeout_ms, fn);
                p.finish(err, usb_last_error(), null, 0);
            }
        });
        return p.id;
    }

    @Override
    public int usb_bulk_transfer_async(int handle, int endpoint, ByteBuffer buffer, int offset, int length,
                                       int timeout_ms, GMFunction callback) {
        return endpointAsync("usb_bulk_transfer_async", UsbTransferType.Bulk, handle, endpoint, buffer, offset, length,
                timeout_ms, callback);
    }

    @Override
    public int usb_interrupt_transfer_async(int handle, int endpoint, ByteBuffer buffer, int offset, int length,
                                            int timeout_ms, GMFunction callback) {
        return endpointAsync("usb_interrupt_transfer_async", UsbTransferType.Interrupt, handle, endpoint, buffer,
                offset, length, timeout_ms, callback);
    }

    @Override
    public int usb_cancel_transfer(int transfer_id) {
        Pending p = pending.get(transfer_id);
        if (p == null) return fail(INVALID_HANDLE, "usb_cancel_transfer: no running transfer " + transfer_id);
        p.cancelled = true;
        if (p.request != null) {
            try { p.request.cancel(); } catch (Exception ignored) { }
            timers.schedule(() -> p.finish(CANCELLED, "the transfer was cancelled", null, 0), CANCEL_GRACE_MS,
                    TimeUnit.MILLISECONDS);
        }
        return OK;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Endpoint and device control
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public int usb_clear_halt(int handle, int endpoint) {
        Dev d = getDev(handle, "usb_clear_halt");
        if (d == null) return INVALID_HANDLE;
        if (endpoint < 0 || endpoint > 255) return fail(INVALID_ARGUMENT, "usb_clear_halt: bad endpoint address");
        long t0 = SystemClock.elapsedRealtime();
        // CLEAR_FEATURE(ENDPOINT_HALT) to the endpoint
        int n = doControl(d, 0x02, 0x01, 0, endpoint, null, 0, CONTROL_TIMEOUT_MS);
        return n >= 0 ? OK : transferError(d, t0, CONTROL_TIMEOUT_MS, "usb_clear_halt");
    }

    @Override
    public int usb_reset_device(int handle) {
        if (getDev(handle, "usb_reset_device") == null) return INVALID_HANDLE;
        return fail(UNSUPPORTED, "usb_reset_device: Android apps cannot reset a USB device");
    }
}
