// GMUSB for Windows, macOS and Linux (libusb 1.0, linked dynamically). Android is AndroidSource/Java/GMUSB.java,
// HTML5 is GMUSB.js.
//
// Threads:
//  - the game thread runs every usb_* call (synchronous transfers block it up to their timeout);
//  - the event thread runs libusb's event loop: asynchronous transfers complete there (the bytes go straight into the
//    game's buffer, then the callback is queued);
//  - the monitor thread re-lists devices: for usb_watch (DeviceAdded / DeviceRemoved) and to notice that an open
//    device was unplugged (Closed), also when no transfer is running.
// Callbacks go through extgen's GMFunction::call (thread-safe; delivered on the game thread on a later frame).
// Lock order: g_m (handles) before g_tm (transfers); neither is held while waiting for libusb or another thread.
#include "GMUSB_native.h"

#if defined(_WIN32)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <winsock2.h>   // struct timeval (libusb_handle_events_timeout_completed)
#endif
#include <libusb.h>
#if defined(_WIN32) && defined(interface)
#undef interface
#endif

#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <cstring>
#include <map>
#include <memory>
#include <mutex>
#include <set>
#include <string>
#include <thread>
#include <vector>
#if defined(__linux__)
#include <unistd.h>   // access
#endif

using namespace gm::wire;
using namespace gm_structs;
using namespace gm_enums;

namespace
{
    constexpr const char* kVersion = "1.0.0";
#if defined(_WIN32)
    constexpr const char* kPlatform = "windows";
#elif defined(__APPLE__)
    constexpr const char* kPlatform = "macos";
#else
    constexpr const char* kPlatform = "linux";
#endif
    constexpr unsigned kStringTimeoutMs = 250;     // each string descriptor read in usb_enumerate(with_strings)
    constexpr int kPresenceMs = 500;               // how often open devices are checked for an unplug
    constexpr int kDefaultWatchMs = 500;
    constexpr int kUdevWaitMs = 500;               // Linux: how long DeviceAdded waits for the udev rule to apply

    constexpr std::int32_t E(UsbError e) { return static_cast<std::int32_t>(e); }

    // -----------------------------------------------------------------------------------------------------------------
    // Errors
    // -----------------------------------------------------------------------------------------------------------------

    std::mutex g_err_m;
    std::string g_last_error;

    void set_error(const std::string& msg)
    {
        std::lock_guard<std::mutex> lk(g_err_m);
        g_last_error = msg;
    }

    std::int32_t fail(UsbError e, const std::string& msg)
    {
        set_error(msg);
        return E(e);
    }

    UsbError map_libusb(int r)
    {
        switch (r)
        {
            case LIBUSB_SUCCESS: return UsbError::Ok;
            case LIBUSB_ERROR_INVALID_PARAM: return UsbError::InvalidArgument;
            case LIBUSB_ERROR_ACCESS: return UsbError::AccessDenied;
            case LIBUSB_ERROR_NO_DEVICE: return UsbError::Disconnected;
            case LIBUSB_ERROR_NOT_FOUND: return UsbError::NotFound;
            case LIBUSB_ERROR_BUSY: return UsbError::Busy;
            case LIBUSB_ERROR_TIMEOUT: return UsbError::Timeout;
            case LIBUSB_ERROR_OVERFLOW: return UsbError::Overflow;
            case LIBUSB_ERROR_PIPE: return UsbError::Stall;
            case LIBUSB_ERROR_NOT_SUPPORTED: return UsbError::Unsupported;
            default: return UsbError::IoFailed;
        }
    }

    std::int32_t fail_lu(const char* fn, int r, const std::string& extra = std::string())
    {
        std::string msg = std::string(fn) + ": " + libusb_strerror(r);
        if (!extra.empty()) msg += " (" + extra + ")";
        return fail(map_libusb(r), msg);
    }

    // -----------------------------------------------------------------------------------------------------------------
    // libusb context, event thread, monitor thread
    // -----------------------------------------------------------------------------------------------------------------

    std::mutex g_init_m;
    libusb_context* g_ctx = nullptr;
    std::string g_init_error;
    std::thread g_event_thread;
    std::atomic<bool> g_run{false};
    std::thread g_monitor_thread;
    std::mutex g_mon_m;
    std::condition_variable g_mon_cv;
    int g_log_level = 0;

    void monitor_main();

    void event_main()
    {
        while (g_run.load())
        {
            timeval tv{0, 100000};   // wake up at least every 100 ms to see g_run
            libusb_handle_events_timeout_completed(g_ctx, &tv, nullptr);
        }
    }

    bool ensure_init()
    {
        std::lock_guard<std::mutex> lk(g_init_m);
        if (g_ctx) return true;
        libusb_context* ctx = nullptr;
        int r = libusb_init_context(&ctx, nullptr, 0);
        if (r != LIBUSB_SUCCESS)
        {
            g_init_error = std::string("libusb could not start: ") + libusb_strerror(r);
            set_error(g_init_error);
            return false;
        }
        g_init_error.clear();
        g_ctx = ctx;
        libusb_set_option(g_ctx, LIBUSB_OPTION_LOG_LEVEL, g_log_level);
        g_run = true;
        g_event_thread = std::thread(event_main);
        g_monitor_thread = std::thread(monitor_main);
        return true;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Strings and descriptors
    // -----------------------------------------------------------------------------------------------------------------

    void append_utf8(std::string& out, std::uint32_t cp)
    {
        if (cp < 0x80) out += static_cast<char>(cp);
        else if (cp < 0x800)
        {
            out += static_cast<char>(0xC0 | (cp >> 6));
            out += static_cast<char>(0x80 | (cp & 0x3F));
        }
        else if (cp < 0x10000)
        {
            out += static_cast<char>(0xE0 | (cp >> 12));
            out += static_cast<char>(0x80 | ((cp >> 6) & 0x3F));
            out += static_cast<char>(0x80 | (cp & 0x3F));
        }
        else
        {
            out += static_cast<char>(0xF0 | (cp >> 18));
            out += static_cast<char>(0x80 | ((cp >> 12) & 0x3F));
            out += static_cast<char>(0x80 | ((cp >> 6) & 0x3F));
            out += static_cast<char>(0x80 | (cp & 0x3F));
        }
    }

    // The first language the device lists (0x0409 US English when it lists none), cached per open handle by callers
    int first_langid(libusb_device_handle* h, unsigned timeout)
    {
        unsigned char b[255];
        int n = libusb_get_string_descriptor(h, 0, 0, b, sizeof b);
        (void)timeout;
        if (n >= 4 && b[1] == LIBUSB_DT_STRING) return b[2] | (b[3] << 8);
        return 0x0409;
    }

    // A string descriptor as UTF-8; returns false and sets *err on failure
    bool read_string(libusb_device_handle* h, int langid, int index, unsigned timeout, std::string& out, int* err)
    {
        out.clear();
        if (index <= 0) return true;
        unsigned char b[255];
        int n = libusb_control_transfer(h, LIBUSB_ENDPOINT_IN, LIBUSB_REQUEST_GET_DESCRIPTOR,
                                        static_cast<std::uint16_t>((LIBUSB_DT_STRING << 8) | index),
                                        static_cast<std::uint16_t>(langid), b, sizeof b, timeout);
        if (n < 0)
        {
            if (err) *err = n;
            return false;
        }
        if (n < 2 || b[1] != LIBUSB_DT_STRING)
        {
            if (err) *err = LIBUSB_ERROR_IO;
            return false;
        }
        int len = std::min<int>(n, b[0]);
        for (int i = 2; i + 1 < len; i += 2)
        {
            std::uint32_t c = static_cast<std::uint32_t>(b[i] | (b[i + 1] << 8));
            if (c >= 0xD800 && c <= 0xDBFF && i + 3 < len)
            {
                std::uint32_t lo = static_cast<std::uint32_t>(b[i + 2] | (b[i + 3] << 8));
                if (lo >= 0xDC00 && lo <= 0xDFFF)
                {
                    c = 0x10000 + ((c - 0xD800) << 10) + (lo - 0xDC00);
                    i += 2;
                }
            }
            if (c == 0) break;
            append_utf8(out, c);
        }
        return true;
    }

    std::string port_path(libusb_device* dev)
    {
        std::uint8_t ports[16];
        int n = libusb_get_port_numbers(dev, ports, 16);
        std::string s = std::to_string(libusb_get_bus_number(dev)) + "-";
        if (n <= 0) return s + "0";   // a root hub
        for (int i = 0; i < n; ++i)
        {
            if (i) s += ".";
            s += std::to_string(ports[i]);
        }
        return s;
    }

    UsbSpeed map_speed(int s)
    {
        switch (s)
        {
            case LIBUSB_SPEED_LOW: return UsbSpeed::Low;
            case LIBUSB_SPEED_FULL: return UsbSpeed::Full;
            case LIBUSB_SPEED_HIGH: return UsbSpeed::High;
            case LIBUSB_SPEED_SUPER: return UsbSpeed::Super;
            case LIBUSB_SPEED_UNKNOWN: return UsbSpeed::Unknown;
            default: return UsbSpeed::SuperPlus;   // SUPER_PLUS and faster
        }
    }

    // May the game open this device? Linux: the rights on its node (udev). Elsewhere only opening it tells: true.
    bool node_access(libusb_device* dev)
    {
#if defined(__linux__)
        char node[64];
        std::snprintf(node, sizeof node, "/dev/bus/usb/%03u/%03u", static_cast<unsigned>(libusb_get_bus_number(dev)),
                      static_cast<unsigned>(libusb_get_device_address(dev)));
        return ::access(node, R_OK | W_OK) == 0;
#else
        (void)dev;
        return true;
#endif
    }

    // The names the OS read when the device was plugged in: no need to open it (or to be allowed to)
    void os_string(libusb_device* dev, libusb_device_string_type type, std::string& out)
    {
        if (!out.empty()) return;
        char b[LIBUSB_DEVICE_STRING_BYTES_MAX] = {0};
        if (libusb_get_device_string(dev, type, b, static_cast<int>(sizeof b)) > 0) out = b;
    }

    // Everything libusb knows about a device. h: an open handle to read strings with (nullptr: only the three names
    // the OS has, and only when names is true).
    UsbDeviceInfo make_info(libusb_device* dev, libusb_device_handle* h, bool has_access, bool names = true)
    {
        UsbDeviceInfo o{};
        o.path = port_path(dev);
        o.bus_number = libusb_get_bus_number(dev);
        o.address = libusb_get_device_address(dev);
        o.bus_speed = map_speed(libusb_get_device_speed(dev));
        o.has_access = has_access;
        o.active_configuration = 0;

        libusb_device_descriptor dd{};
        if (libusb_get_device_descriptor(dev, &dd) != LIBUSB_SUCCESS) return o;
        o.vendor_id = dd.idVendor;
        o.product_id = dd.idProduct;
        o.class_code = dd.bDeviceClass;
        o.subclass_code = dd.bDeviceSubClass;
        o.protocol_code = dd.bDeviceProtocol;
        o.usb_version = dd.bcdUSB;
        o.release_number = dd.bcdDevice;
        o.max_packet_size0 = dd.bMaxPacketSize0;

        int langid = 0x0409;
        if (h)
        {
            langid = first_langid(h, kStringTimeoutMs);
            read_string(h, langid, dd.iManufacturer, kStringTimeoutMs, o.manufacturer, nullptr);
            read_string(h, langid, dd.iProduct, kStringTimeoutMs, o.product, nullptr);
            read_string(h, langid, dd.iSerialNumber, kStringTimeoutMs, o.serial_number, nullptr);
        }
        if (names)
        {
            if (dd.iManufacturer) os_string(dev, LIBUSB_DEVICE_STRING_MANUFACTURER, o.manufacturer);
            if (dd.iProduct) os_string(dev, LIBUSB_DEVICE_STRING_PRODUCT, o.product);
            if (dd.iSerialNumber) os_string(dev, LIBUSB_DEVICE_STRING_SERIAL_NUMBER, o.serial_number);
        }

        libusb_config_descriptor* active = nullptr;
        if (libusb_get_active_config_descriptor(dev, &active) == LIBUSB_SUCCESS && active)
        {
            o.active_configuration = active->bConfigurationValue;
            libusb_free_config_descriptor(active);
        }

        for (int c = 0; c < dd.bNumConfigurations; ++c)
        {
            libusb_config_descriptor* cfg = nullptr;
            if (libusb_get_config_descriptor(dev, static_cast<std::uint8_t>(c), &cfg) != LIBUSB_SUCCESS || !cfg)
                continue;
            UsbConfigurationInfo ci{};
            ci.value = cfg->bConfigurationValue;
            ci.attributes = cfg->bmAttributes;
            // MaxPower is in 2 mA units (USB 2) or 8 mA units (SuperSpeed)
            ci.max_power_ma = cfg->MaxPower * ((o.bus_speed == UsbSpeed::Super || o.bus_speed == UsbSpeed::SuperPlus) ? 8 : 2);
            if (h) read_string(h, langid, cfg->iConfiguration, kStringTimeoutMs, ci.name, nullptr);
            for (int i = 0; i < cfg->bNumInterfaces; ++i)
            {
                const libusb_interface& itf = cfg->interface[i];
                for (int a = 0; a < itf.num_altsetting; ++a)
                {
                    const libusb_interface_descriptor& id = itf.altsetting[a];
                    UsbInterfaceInfo ii{};
                    ii.number = id.bInterfaceNumber;
                    ii.alternate_setting = id.bAlternateSetting;
                    ii.class_code = id.bInterfaceClass;
                    ii.subclass_code = id.bInterfaceSubClass;
                    ii.protocol_code = id.bInterfaceProtocol;
                    if (h) read_string(h, langid, id.iInterface, kStringTimeoutMs, ii.name, nullptr);
                    for (int e = 0; e < id.bNumEndpoints; ++e)
                    {
                        const libusb_endpoint_descriptor& ed = id.endpoint[e];
                        UsbEndpointInfo ei{};
                        ei.address = ed.bEndpointAddress;
                        ei.number = ed.bEndpointAddress & 0x0F;
                        ei.is_in = (ed.bEndpointAddress & 0x80) != 0;
                        ei.transfer_type = static_cast<UsbTransferType>(ed.bmAttributes & 0x03);
                        ei.max_packet_size = ed.wMaxPacketSize;
                        ei.interval = ed.bInterval;
                        ii.endpoints.push_back(ei);
                    }
                    ci.interfaces.push_back(std::move(ii));
                }
            }
            o.configurations.push_back(std::move(ci));
            libusb_free_config_descriptor(cfg);
        }
        return o;
    }

    // libusb_open's error, in the words a game developer needs
    std::int32_t open_error(const char* fn, int r)
    {
#if defined(_WIN32)
        if (r == LIBUSB_ERROR_NOT_SUPPORTED || r == LIBUSB_ERROR_NOT_FOUND)
            return fail(UsbError::NoDriver, std::string(fn) + ": the device has no WinUSB driver (" + libusb_strerror(r) +
                                                "): install WinUSB for it with Zadig, or give the device Microsoft OS "
                                                "descriptors; HID devices: use GMHID");
#endif
#if defined(__linux__)
        if (r == LIBUSB_ERROR_ACCESS)
            return fail(UsbError::AccessDenied, std::string(fn) + ": permission denied: add a udev rule for the device "
                                                                  "(see the GMUSB README)");
#endif
        if (r == LIBUSB_ERROR_ACCESS) return fail(UsbError::AccessDenied, std::string(fn) + ": " + libusb_strerror(r));
        if (r == LIBUSB_ERROR_NO_DEVICE) return fail(UsbError::NotFound, std::string(fn) + ": the device is gone");
        return fail(UsbError::OpenFailed, std::string(fn) + ": " + libusb_strerror(r));
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Handles
    // -----------------------------------------------------------------------------------------------------------------

    struct Device
    {
        std::int32_t handle = 0;
        libusb_device* dev = nullptr;          // referenced while open
        libusb_device_handle* h = nullptr;
        std::mutex cb_m;
        GMFunction callback;                   // guarded by cb_m
        std::string path;
        std::map<int, int> claimed;            // interface -> its alternate setting; game thread only
        std::set<int> endpoints;               // the endpoints those have; game thread only
        std::atomic<bool> disconnected{false};
        std::atomic<std::int32_t> last_transferred{0};
        int langid = -1;                       // game thread only

        GMFunction get_callback()
        {
            std::lock_guard<std::mutex> lk(cb_m);
            return callback;
        }

        void post(const UsbEvent& e)
        {
            GMFunction cb = get_callback();
            if (cb) cb.call(e);
        }
    };

    std::mutex g_m;
    std::map<std::int32_t, std::shared_ptr<Device>> g_devices;
    std::int32_t g_next_handle = 1;

    std::shared_ptr<Device> get(std::int32_t handle, const char* fn)
    {
        {
            std::lock_guard<std::mutex> lk(g_m);
            auto it = g_devices.find(handle);
            if (it != g_devices.end()) return it->second;
        }
        set_error(std::string(fn) + ": invalid handle " + std::to_string(handle));
        return nullptr;
    }

    // Calls fn(interface descriptor) for every alternate setting of the active configuration; false: it is unknown
    template <class F>
    bool for_each_setting(Device& d, F fn)
    {
        libusb_config_descriptor* cfg = nullptr;
        if (libusb_get_active_config_descriptor(d.dev, &cfg) != LIBUSB_SUCCESS || !cfg) return false;
        for (int i = 0; i < cfg->bNumInterfaces; ++i)
            for (int a = 0; a < cfg->interface[i].num_altsetting; ++a) fn(cfg->interface[i].altsetting[a]);
        libusb_free_config_descriptor(cfg);
        return true;
    }

    void refresh_endpoints(Device& d)
    {
        std::set<int> found;
        bool known = for_each_setting(d, [&](const libusb_interface_descriptor& id) {
            auto it = d.claimed.find(id.bInterfaceNumber);
            if (it == d.claimed.end() || it->second != id.bAlternateSetting) return;
            for (int e = 0; e < id.bNumEndpoints; ++e) found.insert(id.endpoint[e].bEndpointAddress);
        });
        if (known) d.endpoints = std::move(found);
    }

    // Same answer on every platform: left to the OS, Linux claims the interface by itself and reports a missing
    // endpoint as an I/O error, while Windows, macOS, Android and browsers refuse.
    bool endpoint_ready(const char* fn, Device& d, std::int32_t endpoint)
    {
        if (d.endpoints.count(endpoint)) return true;
        char hex[8];
        std::snprintf(hex, sizeof hex, "0x%02X", static_cast<unsigned>(endpoint) & 0xFFu);
        set_error(std::string(fn) + ": endpoint " + hex + " is not in a claimed interface (usb_claim_interface, "
                                                          "usb_set_interface_alt_setting)");
        return false;
    }

    UsbEvent make_event(UsbEventType type, std::int32_t handle)
    {
        UsbEvent e{};
        e.type = type;
        e.handle = handle;
        e.error = 0;
        return e;
    }

    void mark_disconnected(Device& d, const std::string& why)
    {
        if (d.disconnected.exchange(true)) return;
        UsbEvent e = make_event(UsbEventType::Closed, d.handle);
        e.error = E(UsbError::Disconnected);
        e.message = why.empty() ? std::string("the device was disconnected") : why;
        set_error(e.message);
        d.post(e);
    }

    // Checks a buffer span; returns its start or nullptr (error set)
    std::uint8_t* span(const char* fn, GMBuffer& buffer, std::int32_t offset, std::int32_t length)
    {
        if (!buffer.data() || offset < 0 || length < 0 ||
            static_cast<std::uint64_t>(offset) + static_cast<std::uint64_t>(length) > buffer.length())
        {
            set_error(std::string(fn) + ": offset " + std::to_string(offset) + " + length " + std::to_string(length) +
                      " is outside the buffer (" + std::to_string(buffer.length()) + " bytes)");
            return nullptr;
        }
        return static_cast<std::uint8_t*>(buffer.data()) + offset;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Asynchronous transfers
    // -----------------------------------------------------------------------------------------------------------------

    struct Pending
    {
        std::int32_t id = 0;
        std::int32_t handle = 0;
        UsbTransferType type = UsbTransferType::Bulk;
        std::int32_t endpoint = 0;
        std::int32_t offset = 0;
        std::int32_t requested = 0;
        bool control_in = false;
        std::uint8_t* user = nullptr;          // the game's buffer at offset
        std::vector<std::uint8_t> control_buf; // control transfers: 8-byte setup + data stage
        libusb_transfer* t = nullptr;
        GMFunction callback;
        std::weak_ptr<Device> device;
    };

    std::mutex g_tm;
    std::condition_variable g_tcv;             // signalled whenever a transfer finishes
    std::map<std::int32_t, std::shared_ptr<Pending>> g_pending;
    std::int32_t g_next_transfer = 1;
    std::vector<std::shared_ptr<Pending>> g_stuck;   // given up on, but libusb may still write to their control_buf

    UsbTransferResult make_result(const Pending& p)
    {
        UsbTransferResult r{};
        r.transfer_id = p.id;
        r.handle = p.handle;
        r.transfer_type = p.type;
        r.endpoint = p.endpoint;
        r.offset = p.offset;
        r.requested = p.requested;
        r.length = 0;
        r.error = 0;
        return r;
    }

    // The callback of a transfer that could not start: called once, transfer_id 0
    std::int32_t reject(const GMFunction& cb, std::int32_t handle, UsbTransferType type, std::int32_t endpoint,
                        std::int32_t offset, std::int32_t length, std::int32_t err)
    {
        if (cb)
        {
            Pending p;
            p.handle = handle;
            p.type = type;
            p.endpoint = endpoint;
            p.offset = offset;
            p.requested = length;
            UsbTransferResult r = make_result(p);
            r.error = err;
            {
                std::lock_guard<std::mutex> lk(g_err_m);
                r.message = g_last_error;
            }
            cb.call(r);
        }
        return err;
    }

    void LIBUSB_CALL on_transfer_done(libusb_transfer* t)
    {
        std::int32_t id = static_cast<std::int32_t>(reinterpret_cast<std::intptr_t>(t->user_data));
        const libusb_transfer_status status = t->status;
        std::shared_ptr<Device> gone;
        {
            // The transfer leaves g_pending only once its bytes and its callback are delivered, under the lock: when
            // usb_close or usb_get_pending_count say nothing is running, the game may free its buffer.
            std::lock_guard<std::mutex> lk(g_tm);
            auto it = g_pending.find(id);
            if (it != g_pending.end())
            {
                std::shared_ptr<Pending> p = it->second;
                UsbTransferResult r = make_result(*p);
                r.length = t->actual_length;
                if (p->type == UsbTransferType::Control && p->control_in && t->actual_length > 0)
                    std::memcpy(p->user, p->control_buf.data() + LIBUSB_CONTROL_SETUP_SIZE,
                                static_cast<std::size_t>(std::min(t->actual_length, p->requested)));
                switch (status)
                {
                    case LIBUSB_TRANSFER_COMPLETED: r.error = E(UsbError::Ok); break;
                    case LIBUSB_TRANSFER_TIMED_OUT: r.error = E(UsbError::Timeout); r.message = "the transfer timed out"; break;
                    case LIBUSB_TRANSFER_CANCELLED: r.error = E(UsbError::Cancelled); r.message = "the transfer was cancelled"; break;
                    case LIBUSB_TRANSFER_STALL: r.error = E(UsbError::Stall); r.message = "the endpoint stalled"; break;
                    case LIBUSB_TRANSFER_OVERFLOW: r.error = E(UsbError::Overflow); r.message = "the device sent more than the buffer holds"; break;
                    case LIBUSB_TRANSFER_NO_DEVICE: r.error = E(UsbError::Disconnected); r.message = "the device was disconnected"; break;
                    default: r.error = E(UsbError::IoFailed); r.message = "the transfer failed"; break;
                }
                p->t = nullptr;
                if (p->callback) p->callback.call(r);
                p->callback = nullptr;
                if (status == LIBUSB_TRANSFER_NO_DEVICE) gone = p->device.lock();
                g_pending.erase(it);
            }
            else
            {
                // cancel_and_wait gave up on it: its buffer can go now
                g_stuck.erase(std::remove_if(g_stuck.begin(), g_stuck.end(),
                                             [&](const std::shared_ptr<Pending>& q) { return q->id == id; }),
                              g_stuck.end());
            }
        }
        libusb_free_transfer(t);
        if (gone) mark_disconnected(*gone, "the device was disconnected");
        g_tcv.notify_all();
    }

    std::int32_t submit_async(const char* fn, std::int32_t handle, UsbTransferType type, std::int32_t endpoint,
                              std::int32_t request_type, std::int32_t request, std::int32_t value, std::int32_t index,
                              GMBuffer& buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms,
                              const GMFunction& callback)
    {
        auto d = get(handle, fn);
        if (!d) return reject(callback, handle, type, endpoint, offset, length, E(UsbError::InvalidHandle));
        if (d->disconnected)
        {
            fail(UsbError::Disconnected, std::string(fn) + ": the device was disconnected");
            return reject(callback, handle, type, endpoint, offset, length, E(UsbError::Disconnected));
        }
        std::uint8_t* p = span(fn, buffer, offset, length);
        if (!p) return reject(callback, handle, type, endpoint, offset, length, E(UsbError::InvalidArgument));
        if (timeout_ms < 0)
        {
            fail(UsbError::InvalidArgument, std::string(fn) + ": timeout_ms must be >= 0");
            return reject(callback, handle, type, endpoint, offset, length, E(UsbError::InvalidArgument));
        }
        if (type == UsbTransferType::Control)
        {
            if (length > 0xFFFF || request_type < 0 || request_type > 255 || request < 0 || request > 255 ||
                value < 0 || value > 0xFFFF || index < 0 || index > 0xFFFF)
            {
                fail(UsbError::InvalidArgument, std::string(fn) + ": request_type / request must be 0-255, value / "
                                                                  "index / length 0-65535");
                return reject(callback, handle, type, endpoint, offset, length, E(UsbError::InvalidArgument));
            }
        }
        else if (endpoint < 0 || endpoint > 255 || (endpoint & 0x0F) == 0)
        {
            fail(UsbError::InvalidArgument, std::string(fn) + ": bad endpoint address " + std::to_string(endpoint));
            return reject(callback, handle, type, endpoint, offset, length, E(UsbError::InvalidArgument));
        }
        else if (!endpoint_ready(fn, *d, endpoint))
            return reject(callback, handle, type, endpoint, offset, length, E(UsbError::NotFound));

        auto pend = std::make_shared<Pending>();
        pend->handle = handle;
        pend->type = type;
        pend->endpoint = endpoint;
        pend->offset = offset;
        pend->requested = length;
        pend->user = p;
        pend->callback = callback;
        pend->device = d;
        libusb_transfer* t = libusb_alloc_transfer(0);
        if (!t)
        {
            fail(UsbError::IoFailed, std::string(fn) + ": out of memory");
            return reject(callback, handle, type, endpoint, offset, length, E(UsbError::IoFailed));
        }
        pend->t = t;
        {
            std::lock_guard<std::mutex> lk(g_tm);
            pend->id = g_next_transfer++;
            if (g_next_transfer <= 0) g_next_transfer = 1;
        }
        void* ud = reinterpret_cast<void*>(static_cast<std::intptr_t>(pend->id));
        unsigned to = static_cast<unsigned>(timeout_ms);
        if (type == UsbTransferType::Control)
        {
            pend->control_in = (request_type & 0x80) != 0;
            pend->control_buf.assign(LIBUSB_CONTROL_SETUP_SIZE + static_cast<std::size_t>(length), 0);
            libusb_fill_control_setup(pend->control_buf.data(), static_cast<std::uint8_t>(request_type),
                                      static_cast<std::uint8_t>(request), static_cast<std::uint16_t>(value),
                                      static_cast<std::uint16_t>(index), static_cast<std::uint16_t>(length));
            if (!pend->control_in && length > 0)
                std::memcpy(pend->control_buf.data() + LIBUSB_CONTROL_SETUP_SIZE, p, static_cast<std::size_t>(length));
            libusb_fill_control_transfer(t, d->h, pend->control_buf.data(), on_transfer_done, ud, to);
        }
        else if (type == UsbTransferType::Bulk)
            libusb_fill_bulk_transfer(t, d->h, static_cast<unsigned char>(endpoint), p, length, on_transfer_done, ud, to);
        else
            libusb_fill_interrupt_transfer(t, d->h, static_cast<unsigned char>(endpoint), p, length, on_transfer_done, ud, to);

        std::int32_t id = pend->id;
        {
            // registered before submitting: a transfer can finish on the event thread before libusb_submit returns
            std::lock_guard<std::mutex> lk(g_tm);
            g_pending[id] = pend;
        }
        int r = libusb_submit_transfer(t);
        if (r != LIBUSB_SUCCESS)
        {
            {
                std::lock_guard<std::mutex> lk(g_tm);
                g_pending.erase(id);
            }
            libusb_free_transfer(t);
            if (r == LIBUSB_ERROR_NO_DEVICE) mark_disconnected(*d, "the device was disconnected");
            fail_lu(fn, r);
            return reject(callback, handle, type, endpoint, offset, length, E(map_libusb(r)));
        }
        return id;
    }

    // Cancels the handle's transfers (0 = all) and waits until their callbacks are queued (at most wait_ms)
    void cancel_and_wait(std::int32_t handle, int wait_ms)
    {
        std::unique_lock<std::mutex> lk(g_tm);
        for (auto& kv : g_pending)
            if ((handle == 0 || kv.second->handle == handle) && kv.second->t) libusb_cancel_transfer(kv.second->t);
        auto any_left = [&] {
            for (auto& kv : g_pending)
                if (handle == 0 || kv.second->handle == handle) return true;
            return false;
        };
        g_tcv.wait_for(lk, std::chrono::milliseconds(wait_ms), [&] { return !any_left(); });
        // Whatever libusb did not hand back in time (a backend that cannot cancel): tell the game anyway
        std::vector<std::shared_ptr<Pending>> stuck;
        for (auto it = g_pending.begin(); it != g_pending.end();)
        {
            if (handle == 0 || it->second->handle == handle)
            {
                stuck.push_back(it->second);
                g_stuck.push_back(it->second);
                it = g_pending.erase(it);
            }
            else ++it;
        }
        lk.unlock();
        for (auto& p : stuck)
        {
            UsbTransferResult r = make_result(*p);
            r.error = E(UsbError::Cancelled);
            r.message = "the transfer was cancelled (the device did not answer the cancel)";
            if (p->callback) p->callback.call(r);
            p->callback = nullptr;
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Closing
    // -----------------------------------------------------------------------------------------------------------------

    void close_device(const std::shared_ptr<Device>& d)
    {
        cancel_and_wait(d->handle, 2000);
        if (d->h)
        {
            for (auto& kv : d->claimed) libusb_release_interface(d->h, kv.first);
            d->claimed.clear();
            libusb_close(d->h);
            d->h = nullptr;
        }
        if (d->dev)
        {
            libusb_unref_device(d->dev);
            d->dev = nullptr;
        }
        std::lock_guard<std::mutex> lk(d->cb_m);
        d->callback = nullptr;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Monitor thread: hot-plug (usb_watch) and unplug detection of open devices
    // -----------------------------------------------------------------------------------------------------------------

    std::mutex g_watch_m;
    GMFunction g_watch_cb;                     // guarded by g_watch_m
    bool g_watching = false;
    int g_watch_ms = kDefaultWatchMs;
    bool g_watch_primed = false;               // the first listing after usb_watch only records what is there
    std::map<std::string, UsbDeviceInfo> g_known;   // key: path@address
    std::map<std::string, std::chrono::steady_clock::time_point> g_new;   // plugged in, waiting for udev's rights

    std::string key_of(libusb_device* dev)
    {
        return port_path(dev) + "@" + std::to_string(libusb_get_device_address(dev));
    }

    void monitor_tick(bool watch, GMFunction cb)
    {
        libusb_device** list = nullptr;
        ssize_t n = libusb_get_device_list(g_ctx, &list);
        if (n < 0) return;

        // open devices still listed?
        std::vector<std::shared_ptr<Device>> open;
        {
            std::lock_guard<std::mutex> lk(g_m);
            for (auto& kv : g_devices) open.push_back(kv.second);
        }
        for (auto& d : open)
        {
            if (d->disconnected || !d->dev) continue;
            bool found = false;
            for (ssize_t i = 0; i < n && !found; ++i) found = (list[i] == d->dev);
            if (!found) mark_disconnected(*d, "the device was disconnected");
        }

        if (watch)
        {
            std::map<std::string, libusb_device*> now;
            for (ssize_t i = 0; i < n; ++i) now[key_of(list[i])] = list[i];
            std::vector<UsbDeviceInfo> added, removed;
            {
                std::lock_guard<std::mutex> lk(g_watch_m);
                for (auto it = g_known.begin(); it != g_known.end();)
                {
                    if (!now.count(it->first))
                    {
                        removed.push_back(it->second);
                        it = g_known.erase(it);
                    }
                    else ++it;
                }
                std::vector<std::pair<std::string, libusb_device*>> fresh;
                for (auto& kv : now)
                    if (!g_known.count(kv.first)) fresh.push_back(kv);
                for (auto it = g_new.begin(); it != g_new.end();)
                    it = now.count(it->first) ? std::next(it) : g_new.erase(it);
                for (auto& kv : fresh)
                {
                    // Linux: the kernel lists a device a moment before udev gives the player access to it
                    bool ok = node_access(kv.second);
                    if (!ok)
                    {
                        auto t = std::chrono::steady_clock::now();
                        auto first = g_new.emplace(kv.first, t).first->second;
                        if (t - first < std::chrono::milliseconds(kUdevWaitMs)) continue;
                    }
                    g_new.erase(kv.first);
                    libusb_device_handle* h = nullptr;
                    ok = ok && libusb_open(kv.second, &h) == LIBUSB_SUCCESS;
                    UsbDeviceInfo info = make_info(kv.second, ok ? h : nullptr, ok);
                    if (h) libusb_close(h);
                    g_known[kv.first] = info;
                    if (g_watch_primed) added.push_back(info);
                }
                g_watch_primed = true;
            }
            if (cb)
            {
                for (auto& info : removed)
                {
                    UsbEvent e = make_event(UsbEventType::DeviceRemoved, 0);
                    e.device = info;
                    cb.call(e);
                }
                for (auto& info : added)
                {
                    UsbEvent e = make_event(UsbEventType::DeviceAdded, 0);
                    e.device = info;
                    cb.call(e);
                }
            }
        }
        libusb_free_device_list(list, 1);
    }

    void monitor_main()
    {
        auto last_presence = std::chrono::steady_clock::now();
        auto last_watch = last_presence;
        while (g_run.load())
        {
            bool watch;
            int watch_ms;
            GMFunction cb;
            {
                std::lock_guard<std::mutex> lk(g_watch_m);
                watch = g_watching;
                watch_ms = g_watch_ms;
                cb = g_watch_cb;
            }
            bool any_open;
            {
                std::lock_guard<std::mutex> lk(g_m);
                any_open = !g_devices.empty();
            }
            auto now = std::chrono::steady_clock::now();
            auto since = [&](std::chrono::steady_clock::time_point t) {
                return static_cast<int>(std::chrono::duration_cast<std::chrono::milliseconds>(now - t).count());
            };
            bool do_watch = watch && since(last_watch) >= watch_ms;
            bool do_presence = any_open && since(last_presence) >= kPresenceMs;
            if (do_watch || do_presence)
            {
                monitor_tick(do_watch, cb);
                last_presence = now;
                if (do_watch) last_watch = now;
            }
            std::unique_lock<std::mutex> lk(g_mon_m);
            g_mon_cv.wait_for(lk, std::chrono::milliseconds(50), [] { return !g_run.load(); });
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Opening
    // -----------------------------------------------------------------------------------------------------------------

    std::int32_t register_open(libusb_device* dev, libusb_device_handle* h, const GMFunction& callback)
    {
        auto d = std::make_shared<Device>();
        d->dev = libusb_ref_device(dev);
        d->h = h;
        d->callback = callback;
        d->path = port_path(dev);
        libusb_set_auto_detach_kernel_driver(h, 1);   // Linux; NOT_SUPPORTED elsewhere (ignored)
        {
            std::lock_guard<std::mutex> lk(g_m);
            d->handle = g_next_handle++;
            g_devices[d->handle] = d;
        }
        UsbEvent e = make_event(UsbEventType::Opened, d->handle);
        e.device = make_info(dev, h, true);
        d->post(e);
        return d->handle;
    }

    // The class is the device's own or one of its interfaces'
    bool has_class(const UsbDeviceInfo& d, std::int32_t class_code)
    {
        if (d.class_code == class_code) return true;
        for (auto& c : d.configurations)
            for (auto& i : c.interfaces)
                if (i.class_code == class_code) return true;
        return false;
    }

    std::int32_t sync_transfer(const char* fn, std::int32_t handle, int kind, std::int32_t endpoint,
                               GMBuffer& buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms)
    {
        auto d = get(handle, fn);
        if (!d) return E(UsbError::InvalidHandle);
        d->last_transferred = 0;
        if (d->disconnected) return fail(UsbError::Disconnected, std::string(fn) + ": the device was disconnected");
        std::uint8_t* p = span(fn, buffer, offset, length);
        if (!p) return E(UsbError::InvalidArgument);
        if (timeout_ms < 0) return fail(UsbError::InvalidArgument, std::string(fn) + ": timeout_ms must be >= 0");
        if (endpoint < 0 || endpoint > 255 || (endpoint & 0x0F) == 0)
            return fail(UsbError::InvalidArgument, std::string(fn) + ": bad endpoint address " + std::to_string(endpoint));
        if (!endpoint_ready(fn, *d, endpoint)) return E(UsbError::NotFound);
        int moved = 0;
        int r = (kind == 2)
                    ? libusb_bulk_transfer(d->h, static_cast<unsigned char>(endpoint), p, length, &moved,
                                           static_cast<unsigned>(timeout_ms))
                    : libusb_interrupt_transfer(d->h, static_cast<unsigned char>(endpoint), p, length, &moved,
                                                static_cast<unsigned>(timeout_ms));
        d->last_transferred = moved;
        if (r != LIBUSB_SUCCESS)
        {
            if (r == LIBUSB_ERROR_NO_DEVICE) mark_disconnected(*d, "the device was disconnected");
            return fail_lu(fn, r, std::to_string(moved) + " bytes moved");
        }
        return moved;
    }
}   // namespace

// =====================================================================================================================
// General
// =====================================================================================================================

std::string usb_get_version()
{
    const libusb_version* v = libusb_get_version();
    return std::string("GMUSB ") + kVersion + " (libusb " + std::to_string(v->major) + "." + std::to_string(v->minor) +
           "." + std::to_string(v->micro) + ", " + kPlatform + ")";
}

std::string usb_last_error()
{
    std::lock_guard<std::mutex> lk(g_err_m);
    return g_last_error;
}

bool usb_is_supported()
{
    return ensure_init();
}

void usb_shutdown()
{
    {
        std::lock_guard<std::mutex> lk(g_init_m);
        if (!g_ctx) return;
    }
    {
        std::lock_guard<std::mutex> lk(g_watch_m);
        g_watching = false;
        g_watch_cb = nullptr;
        g_known.clear();
        g_new.clear();
    }
    cancel_and_wait(0, 2000);
    std::vector<std::shared_ptr<Device>> all;
    {
        std::lock_guard<std::mutex> lk(g_m);
        for (auto& kv : g_devices) all.push_back(kv.second);
        g_devices.clear();
    }
    for (auto& d : all) close_device(d);

    std::lock_guard<std::mutex> lk(g_init_m);
    g_run = false;
    g_mon_cv.notify_all();
    libusb_interrupt_event_handler(g_ctx);
    if (g_event_thread.joinable()) g_event_thread.join();
    if (g_monitor_thread.joinable()) g_monitor_thread.join();
    libusb_exit(g_ctx);
    g_ctx = nullptr;
}

std::int32_t usb_get_open_count()
{
    std::lock_guard<std::mutex> lk(g_m);
    return static_cast<std::int32_t>(g_devices.size());
}

std::int32_t usb_get_pending_count()
{
    std::lock_guard<std::mutex> lk(g_tm);
    return static_cast<std::int32_t>(g_pending.size());
}

std::int32_t usb_set_log_level(std::int32_t level)
{
    if (level < 0 || level > 4) return fail(UsbError::InvalidArgument, "usb_set_log_level: level must be 0-4");
    g_log_level = level;
    std::lock_guard<std::mutex> lk(g_init_m);
    if (g_ctx) libusb_set_option(g_ctx, LIBUSB_OPTION_LOG_LEVEL, level);
    return E(UsbError::Ok);
}

// =====================================================================================================================
// Finding devices
// =====================================================================================================================

std::vector<UsbDeviceInfo> usb_enumerate(std::int32_t vendor_id, std::int32_t product_id, bool with_strings)
{
    std::vector<UsbDeviceInfo> out;
    if (!ensure_init()) return out;
    libusb_device** list = nullptr;
    ssize_t n = libusb_get_device_list(g_ctx, &list);
    if (n < 0)
    {
        fail_lu("usb_enumerate", static_cast<int>(n));
        return out;
    }
    for (ssize_t i = 0; i < n; ++i)
    {
        libusb_device_descriptor dd{};
        if (libusb_get_device_descriptor(list[i], &dd) != LIBUSB_SUCCESS) continue;
        if (vendor_id != 0 && dd.idVendor != vendor_id) continue;
        if (product_id != 0 && dd.idProduct != product_id) continue;
        libusb_device_handle* h = nullptr;
        bool access = node_access(list[i]);
        if (with_strings && access)
        {
            access = libusb_open(list[i], &h) == LIBUSB_SUCCESS;
            if (!access) h = nullptr;
        }
        out.push_back(make_info(list[i], h, access, with_strings));
        if (h) libusb_close(h);
    }
    libusb_free_device_list(list, 1);
    return out;
}

std::int32_t usb_watch(const GMFunction& callback, std::int32_t interval_ms)
{
    if (!ensure_init()) return E(UsbError::Unsupported);
    if (interval_ms != 0 && (interval_ms < 100 || interval_ms > 10000))
        return fail(UsbError::InvalidArgument, "usb_watch: interval_ms must be 100-10000 (0 = 500)");
    std::lock_guard<std::mutex> lk(g_watch_m);
    g_watch_cb = callback;
    g_watch_ms = interval_ms == 0 ? kDefaultWatchMs : interval_ms;
    if (!g_watching)
    {
        g_known.clear();
        g_new.clear();
        g_watch_primed = false;
        // record what is there now, so only later changes are reported
        libusb_device** list = nullptr;
        ssize_t n = libusb_get_device_list(g_ctx, &list);
        if (n >= 0)
        {
            for (ssize_t i = 0; i < n; ++i) g_known[key_of(list[i])] = make_info(list[i], nullptr, node_access(list[i]));
            libusb_free_device_list(list, 1);
            g_watch_primed = true;
        }
    }
    g_watching = true;
    return E(UsbError::Ok);
}

std::int32_t usb_unwatch()
{
    std::lock_guard<std::mutex> lk(g_watch_m);
    g_watching = false;
    g_watch_cb = nullptr;
    g_known.clear();
    g_new.clear();
    return E(UsbError::Ok);
}

std::int32_t usb_request_access(std::int32_t vendor_id, std::int32_t product_id, std::int32_t class_code,
                                const GMFunction& callback)
{
    UsbAccessResult r{};
    if (!ensure_init())
    {
        r.success = false;
        r.error = E(UsbError::Unsupported);
        r.message = usb_last_error();
        if (callback) callback.call(r);
        return r.error;
    }
    // Desktop: nothing to ask. Every matching device is listed (has_access from a test open).
    for (auto& d : usb_enumerate(vendor_id, product_id, true))
        if (class_code < 0 || has_class(d, class_code)) r.devices.push_back(std::move(d));
    r.success = false;
    for (auto& d : r.devices) r.success = r.success || d.has_access;
    r.error = r.success ? E(UsbError::Ok) : E(r.devices.empty() ? UsbError::NotFound : UsbError::AccessDenied);
    r.message = r.success ? std::string("desktop: no permission needed")
                          : (r.devices.empty() ? std::string("no matching device")
                                               : std::string(
#if defined(__linux__)
                                                     "the player may not open the device: add a udev rule for it (see "
                                                     "the GMUSB README)"
#else
                                                     "no matching device can be opened (driver / permissions)"
#endif
                                                     ));
    if (!r.success) set_error("usb_request_access: " + r.message);
    if (callback) callback.call(r);
    return E(UsbError::Ok);
}

bool usb_has_access(std::string_view path)
{
    if (path.empty() || !ensure_init()) return false;
#if defined(__linux__)
    libusb_device** list = nullptr;
    ssize_t n = libusb_get_device_list(g_ctx, &list);
    if (n < 0) return false;
    bool ok = false;
    for (ssize_t i = 0; i < n && !ok; ++i) ok = port_path(list[i]) == path && node_access(list[i]);
    libusb_free_device_list(list, 1);
    return ok;
#else
    return true;   // only opening it tells
#endif
}

// =====================================================================================================================
// Opening and closing
// =====================================================================================================================

std::int32_t usb_open(std::int32_t vendor_id, std::int32_t product_id, std::string_view serial_number,
                      const GMFunction& callback)
{
    if (!ensure_init()) return E(UsbError::Unsupported);
    if (vendor_id < 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF)
        return fail(UsbError::InvalidArgument, "usb_open: vendor_id / product_id must be 0-65535");
    libusb_device** list = nullptr;
    ssize_t n = libusb_get_device_list(g_ctx, &list);
    if (n < 0) return fail_lu("usb_open", static_cast<int>(n));
    int last_err = 0;
    bool any = false;
    std::int32_t result = 0;
    for (ssize_t i = 0; i < n && result <= 0; ++i)
    {
        libusb_device_descriptor dd{};
        if (libusb_get_device_descriptor(list[i], &dd) != LIBUSB_SUCCESS) continue;
        if (vendor_id != 0 && dd.idVendor != vendor_id) continue;
        if (product_id != 0 && dd.idProduct != product_id) continue;
        any = true;
        libusb_device_handle* h = nullptr;
        int r = libusb_open(list[i], &h);
        if (r != LIBUSB_SUCCESS)
        {
            last_err = r;
            continue;
        }
        if (!serial_number.empty())
        {
            std::string s;
            int lang = first_langid(h, 1000);
            if (!read_string(h, lang, dd.iSerialNumber, 1000, s, nullptr) || s != serial_number)
            {
                libusb_close(h);
                continue;
            }
        }
        result = register_open(list[i], h, callback);
    }
    libusb_free_device_list(list, 1);
    if (result > 0) return result;
    if (any && last_err != 0) return open_error("usb_open", last_err);
    char ids[32];
    std::snprintf(ids, sizeof ids, "%04X:%04X", vendor_id, product_id);
    return fail(UsbError::NotFound, std::string("usb_open: no device ") + ids +
                                        (serial_number.empty() ? "" : " with serial " + std::string(serial_number)));
}

std::int32_t usb_open_path(std::string_view path, const GMFunction& callback)
{
    if (!ensure_init()) return E(UsbError::Unsupported);
    if (path.empty()) return fail(UsbError::InvalidArgument, "usb_open_path: empty path");
    libusb_device** list = nullptr;
    ssize_t n = libusb_get_device_list(g_ctx, &list);
    if (n < 0) return fail_lu("usb_open_path", static_cast<int>(n));
    std::int32_t result = fail(UsbError::NotFound, "usb_open_path: no device at " + std::string(path));
    for (ssize_t i = 0; i < n; ++i)
    {
        if (port_path(list[i]) != path) continue;
        libusb_device_handle* h = nullptr;
        int r = libusb_open(list[i], &h);
        result = (r == LIBUSB_SUCCESS) ? register_open(list[i], h, callback) : open_error("usb_open_path", r);
        break;
    }
    libusb_free_device_list(list, 1);
    return result;
}

std::int32_t usb_close(std::int32_t handle)
{
    std::shared_ptr<Device> d;
    {
        std::lock_guard<std::mutex> lk(g_m);
        auto it = g_devices.find(handle);
        if (it == g_devices.end())
            return fail(UsbError::InvalidHandle, "usb_close: invalid handle " + std::to_string(handle));
        d = it->second;
        g_devices.erase(it);
    }
    close_device(d);
    return E(UsbError::Ok);
}

bool usb_is_open(std::int32_t handle)
{
    std::lock_guard<std::mutex> lk(g_m);
    auto it = g_devices.find(handle);
    return it != g_devices.end() && !it->second->disconnected;
}

std::optional<UsbDeviceInfo> usb_get_device_info(std::int32_t handle)
{
    auto d = get(handle, "usb_get_device_info");
    if (!d) return std::nullopt;
    return make_info(d->dev, d->disconnected ? nullptr : d->h, true);
}

std::string usb_get_string_descriptor(std::int32_t handle, std::int32_t index)
{
    auto d = get(handle, "usb_get_string_descriptor");
    if (!d) return std::string();
    if (index <= 0 || index > 255)
    {
        set_error("usb_get_string_descriptor: index must be 1-255");
        return std::string();
    }
    if (d->langid < 0) d->langid = first_langid(d->h, 1000);
    std::string s;
    int err = 0;
    if (!read_string(d->h, d->langid, index, 1000, s, &err))
    {
        fail_lu("usb_get_string_descriptor", err);
        if (err == LIBUSB_ERROR_NO_DEVICE) mark_disconnected(*d, "the device was disconnected");
        return std::string();
    }
    return s;
}

// =====================================================================================================================
// Configurations and interfaces
// =====================================================================================================================

std::int32_t usb_get_configuration(std::int32_t handle)
{
    auto d = get(handle, "usb_get_configuration");
    if (!d) return E(UsbError::InvalidHandle);
    int c = 0;
    int r = libusb_get_configuration(d->h, &c);
    return r == LIBUSB_SUCCESS ? c : fail_lu("usb_get_configuration", r);
}

std::int32_t usb_set_configuration(std::int32_t handle, std::int32_t value)
{
    auto d = get(handle, "usb_set_configuration");
    if (!d) return E(UsbError::InvalidHandle);
    if (value < -1 || value > 255) return fail(UsbError::InvalidArgument, "usb_set_configuration: value must be 0-255");
    int r = libusb_set_configuration(d->h, value);
    return r == LIBUSB_SUCCESS ? E(UsbError::Ok) : fail_lu("usb_set_configuration", r);
}

std::int32_t usb_claim_interface(std::int32_t handle, std::int32_t interface_number)
{
    auto d = get(handle, "usb_claim_interface");
    if (!d) return E(UsbError::InvalidHandle);
    if (interface_number < 0 || interface_number > 255)
        return fail(UsbError::InvalidArgument, "usb_claim_interface: interface_number must be 0-255");
    if (d->disconnected) return fail(UsbError::Disconnected, "usb_claim_interface: the device was disconnected");
    bool there = false;
    bool known = for_each_setting(*d, [&](const libusb_interface_descriptor& id) {
        there = there || id.bInterfaceNumber == interface_number;
    });
    if (known && !there)
        return fail(UsbError::NotFound, "usb_claim_interface: the device has no interface " + std::to_string(interface_number));
    int r = libusb_claim_interface(d->h, interface_number);
    if (r != LIBUSB_SUCCESS)
    {
#if defined(_WIN32)
        if (r == LIBUSB_ERROR_NOT_FOUND || r == LIBUSB_ERROR_NOT_SUPPORTED)
            return fail(UsbError::NoDriver, "usb_claim_interface: interface " + std::to_string(interface_number) +
                                                " has no WinUSB driver (" + libusb_strerror(r) + "): install it with Zadig");
#endif
        return fail_lu("usb_claim_interface", r, "interface " + std::to_string(interface_number));
    }
    d->claimed.emplace(interface_number, 0);   // claimed already: keeps its alternate setting
    refresh_endpoints(*d);
    return E(UsbError::Ok);
}

std::int32_t usb_release_interface(std::int32_t handle, std::int32_t interface_number)
{
    auto d = get(handle, "usb_release_interface");
    if (!d) return E(UsbError::InvalidHandle);
    if (!d->claimed.count(interface_number))
        return fail(UsbError::NotFound, "usb_release_interface: interface " + std::to_string(interface_number) +
                                            " is not claimed");
    d->claimed.erase(interface_number);
    refresh_endpoints(*d);
    int r = libusb_release_interface(d->h, interface_number);
    return (r == LIBUSB_SUCCESS || r == LIBUSB_ERROR_NO_DEVICE) ? E(UsbError::Ok) : fail_lu("usb_release_interface", r);
}

std::int32_t usb_set_interface_alt_setting(std::int32_t handle, std::int32_t interface_number,
                                           std::int32_t alternate_setting)
{
    auto d = get(handle, "usb_set_interface_alt_setting");
    if (!d) return E(UsbError::InvalidHandle);
    if (interface_number < 0 || interface_number > 255 || alternate_setting < 0 || alternate_setting > 255)
        return fail(UsbError::InvalidArgument, "usb_set_interface_alt_setting: numbers must be 0-255");
    int r = libusb_set_interface_alt_setting(d->h, interface_number, alternate_setting);
    if (r != LIBUSB_SUCCESS) return fail_lu("usb_set_interface_alt_setting", r);
    d->claimed[interface_number] = alternate_setting;
    refresh_endpoints(*d);
    return E(UsbError::Ok);
}

bool usb_kernel_driver_active(std::int32_t handle, std::int32_t interface_number)
{
    auto d = get(handle, "usb_kernel_driver_active");
    if (!d) return false;
    int r = libusb_kernel_driver_active(d->h, interface_number);
    if (r < 0 && r != LIBUSB_ERROR_NOT_SUPPORTED) fail_lu("usb_kernel_driver_active", r);
    return r == 1;
}

std::int32_t usb_detach_kernel_driver(std::int32_t handle, std::int32_t interface_number)
{
    auto d = get(handle, "usb_detach_kernel_driver");
    if (!d) return E(UsbError::InvalidHandle);
    int r = libusb_detach_kernel_driver(d->h, interface_number);
    return r == LIBUSB_SUCCESS ? E(UsbError::Ok) : fail_lu("usb_detach_kernel_driver", r);
}

std::int32_t usb_attach_kernel_driver(std::int32_t handle, std::int32_t interface_number)
{
    auto d = get(handle, "usb_attach_kernel_driver");
    if (!d) return E(UsbError::InvalidHandle);
    int r = libusb_attach_kernel_driver(d->h, interface_number);
    return r == LIBUSB_SUCCESS ? E(UsbError::Ok) : fail_lu("usb_attach_kernel_driver", r);
}

std::int32_t usb_set_auto_detach_kernel_driver(std::int32_t handle, bool enable)
{
    auto d = get(handle, "usb_set_auto_detach_kernel_driver");
    if (!d) return E(UsbError::InvalidHandle);
    int r = libusb_set_auto_detach_kernel_driver(d->h, enable ? 1 : 0);
    return (r == LIBUSB_SUCCESS || r == LIBUSB_ERROR_NOT_SUPPORTED) ? E(UsbError::Ok)
                                                                    : fail_lu("usb_set_auto_detach_kernel_driver", r);
}

// =====================================================================================================================
// Synchronous transfers
// =====================================================================================================================

std::int32_t usb_control_transfer(std::int32_t handle, std::int32_t request_type, std::int32_t request,
                                  std::int32_t value, std::int32_t index, GMBuffer buffer, std::int32_t offset,
                                  std::int32_t length, std::int32_t timeout_ms)
{
    auto d = get(handle, "usb_control_transfer");
    if (!d) return E(UsbError::InvalidHandle);
    d->last_transferred = 0;
    if (d->disconnected) return fail(UsbError::Disconnected, "usb_control_transfer: the device was disconnected");
    std::uint8_t* p = span("usb_control_transfer", buffer, offset, length);
    if (!p) return E(UsbError::InvalidArgument);
    if (length > 0xFFFF || request_type < 0 || request_type > 255 || request < 0 || request > 255 || value < 0 ||
        value > 0xFFFF || index < 0 || index > 0xFFFF || timeout_ms < 0)
        return fail(UsbError::InvalidArgument, "usb_control_transfer: request_type / request must be 0-255, value / "
                                               "index / length 0-65535, timeout_ms >= 0");
    int r = libusb_control_transfer(d->h, static_cast<std::uint8_t>(request_type), static_cast<std::uint8_t>(request),
                                    static_cast<std::uint16_t>(value), static_cast<std::uint16_t>(index), p,
                                    static_cast<std::uint16_t>(length), static_cast<unsigned>(timeout_ms));
    if (r < 0)
    {
        if (r == LIBUSB_ERROR_NO_DEVICE) mark_disconnected(*d, "the device was disconnected");
        return fail_lu("usb_control_transfer", r);
    }
    d->last_transferred = r;
    return r;
}

std::int32_t usb_bulk_transfer(std::int32_t handle, std::int32_t endpoint, GMBuffer buffer, std::int32_t offset,
                               std::int32_t length, std::int32_t timeout_ms)
{
    return sync_transfer("usb_bulk_transfer", handle, 2, endpoint, buffer, offset, length, timeout_ms);
}

std::int32_t usb_interrupt_transfer(std::int32_t handle, std::int32_t endpoint, GMBuffer buffer, std::int32_t offset,
                                    std::int32_t length, std::int32_t timeout_ms)
{
    return sync_transfer("usb_interrupt_transfer", handle, 3, endpoint, buffer, offset, length, timeout_ms);
}

std::int32_t usb_get_last_transferred(std::int32_t handle)
{
    auto d = get(handle, "usb_get_last_transferred");
    if (!d) return E(UsbError::InvalidHandle);
    return d->last_transferred.load();
}

// =====================================================================================================================
// Asynchronous transfers
// =====================================================================================================================

std::int32_t usb_control_transfer_async(std::int32_t handle, std::int32_t request_type, std::int32_t request,
                                        std::int32_t value, std::int32_t index, GMBuffer buffer, std::int32_t offset,
                                        std::int32_t length, std::int32_t timeout_ms, const GMFunction& callback)
{
    return submit_async("usb_control_transfer_async", handle, UsbTransferType::Control, 0, request_type, request,
                        value, index, buffer, offset, length, timeout_ms, callback);
}

std::int32_t usb_bulk_transfer_async(std::int32_t handle, std::int32_t endpoint, GMBuffer buffer, std::int32_t offset,
                                     std::int32_t length, std::int32_t timeout_ms, const GMFunction& callback)
{
    return submit_async("usb_bulk_transfer_async", handle, UsbTransferType::Bulk, endpoint, 0, 0, 0, 0, buffer, offset,
                        length, timeout_ms, callback);
}

std::int32_t usb_interrupt_transfer_async(std::int32_t handle, std::int32_t endpoint, GMBuffer buffer,
                                          std::int32_t offset, std::int32_t length, std::int32_t timeout_ms,
                                          const GMFunction& callback)
{
    return submit_async("usb_interrupt_transfer_async", handle, UsbTransferType::Interrupt, endpoint, 0, 0, 0, 0,
                        buffer, offset, length, timeout_ms, callback);
}

std::int32_t usb_cancel_transfer(std::int32_t transfer_id)
{
    std::lock_guard<std::mutex> lk(g_tm);
    auto it = g_pending.find(transfer_id);
    if (it == g_pending.end() || !it->second->t)
        return fail(UsbError::InvalidHandle, "usb_cancel_transfer: no running transfer " + std::to_string(transfer_id));
    int r = libusb_cancel_transfer(it->second->t);
    if (r == LIBUSB_SUCCESS || r == LIBUSB_ERROR_NOT_FOUND) return E(UsbError::Ok);   // NOT_FOUND: finishing now
    return fail_lu("usb_cancel_transfer", r);
}

// =====================================================================================================================
// Endpoint and device control
// =====================================================================================================================

std::int32_t usb_clear_halt(std::int32_t handle, std::int32_t endpoint)
{
    auto d = get(handle, "usb_clear_halt");
    if (!d) return E(UsbError::InvalidHandle);
    if (endpoint < 0 || endpoint > 255) return fail(UsbError::InvalidArgument, "usb_clear_halt: bad endpoint address");
    int r = libusb_clear_halt(d->h, static_cast<unsigned char>(endpoint));
    return r == LIBUSB_SUCCESS ? E(UsbError::Ok) : fail_lu("usb_clear_halt", r);
}

std::int32_t usb_reset_device(std::int32_t handle)
{
    auto d = get(handle, "usb_reset_device");
    if (!d) return E(UsbError::InvalidHandle);
    int r = libusb_reset_device(d->h);
    if (r == LIBUSB_SUCCESS) return E(UsbError::Ok);
    if (r == LIBUSB_ERROR_NOT_FOUND)   // it re-enumerated as a new device: this handle is done
    {
        mark_disconnected(*d, "the device re-enumerated after the reset: open it again");
        return E(UsbError::Ok);
    }
    return fail_lu("usb_reset_device", r);
}
