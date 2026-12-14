// GMUSB for HTML5: WebUSB (Chrome, Edge, Opera on desktop and Chrome on Android, in a secure context: https or
// localhost).
//
// The extension's GML wrappers (made by extgen) call these functions with GameMaker buffers: on HTML5
// buffer_get_address() gives the buffer's ArrayBuffer, so this file reads the arguments and writes the results in
// extgen's wire format (little endian; string = u32 length + UTF-8 bytes + NUL; optional = presence byte; array =
// u32 count + items; struct = its fields in order; enum = s32) exactly like the native glue does. Callbacks go
// through the same queue as on the other platforms: GML's dispatcher calls __EXT_NATIVE__GMUSB_invocation_handler
// every frame.
//
// What WebUSB changes (see the README):
// - A page only sees devices the player picked in the browser's chooser (usb_request_access, from a click).
// - Everything is asynchronous. usb_open answers with a handle at once and the Opened event when the device is open.
//   usb_set_configuration / usb_claim_interface / usb_release_interface / usb_set_interface_alt_setting /
//   usb_clear_halt / usb_reset_device check what they can, return Ok and run in order; a failure comes as an Error
//   event. Transfers queued after them wait for them.
// - Synchronous transfers and usb_get_string_descriptor answer Unsupported: use the _async transfers.
// - WebUSB cannot cancel one transfer. usb_cancel_transfer and the timeout answer the callback at once (Cancelled /
//   Timeout) and drop what the device sends for that transfer later; usb_close and unplugging stop everything.
// - The browser blocks some interface classes (HID, mass storage, audio, video...): use GMHID for HID devices.
//
// ?usb_mock=1 in the page's URL replaces navigator.usb with one simulated device (1209:0001 "GMUSB Mock loopback",
// vendor interface 0 with bulk endpoints 0x01 OUT / 0x81 IN that echo), for tests without hardware.

var GMUSB_state = null;

(function () {
    'use strict';

    var VERSION = 'GMUSB 1.0.0 (HTML5 WebUSB)';

    // UsbError
    var OK = 0, INVALID_HANDLE = -1, INVALID_ARGUMENT = -2, NOT_FOUND = -3, ACCESS_DENIED = -4, OPEN_FAILED = -5,
        IO_FAILED = -6, DISCONNECTED = -7, UNSUPPORTED = -8, BUSY = -9, TIMEOUT = -10, STALL = -11, OVERFLOW = -12,
        CANCELLED = -13, NOT_READY = -14;
    // UsbEventType
    var EV_OPENED = 0, EV_CLOSED = 1, EV_ERROR = 2, EV_ADDED = 3, EV_REMOVED = 4;
    // UsbTransferType
    var T_CONTROL = 0, T_ISO = 1, T_BULK = 2, T_INTERRUPT = 3;
    // extgen codec ids (gm_struct_traits)
    var CODEC_RESULT = 1, CODEC_EVENT = 5, CODEC_ACCESS = 6;

    // -----------------------------------------------------------------------------------------------------------------
    // Wire format
    // -----------------------------------------------------------------------------------------------------------------

    var utf8Encoder = (typeof TextEncoder !== 'undefined') ? new TextEncoder() : null;
    var utf8Decoder = (typeof TextDecoder !== 'undefined') ? new TextDecoder() : null;

    function bytesOf(ab) {
        if (ab instanceof ArrayBuffer) return new Uint8Array(ab);
        if (ab && ab.buffer instanceof ArrayBuffer) return new Uint8Array(ab.buffer, ab.byteOffset || 0, ab.byteLength);
        return null;
    }

    function Reader(ab, len) {
        this.u8 = bytesOf(ab) || new Uint8Array(0);
        this.v = new DataView(this.u8.buffer, this.u8.byteOffset, this.u8.byteLength);
        this.p = 0;
        this.len = len | 0;
    }
    Reader.prototype.s32 = function () { var x = this.v.getInt32(this.p, true); this.p += 4; return x; };
    Reader.prototype.u32 = function () { var x = this.v.getUint32(this.p, true); this.p += 4; return x; };
    Reader.prototype.u64 = function () {
        var lo = this.v.getUint32(this.p, true), hi = this.v.getUint32(this.p + 4, true);
        this.p += 8;
        return { lo: lo, hi: hi };
    };
    Reader.prototype.bool = function () { var x = this.u8[this.p] !== 0; this.p += 1; return x; };
    Reader.prototype.str = function () {
        var n = this.u32();
        var b = this.u8.subarray(this.p, this.p + n);
        this.p += n;
        if (this.p < this.u8.length && this.u8[this.p] === 0) this.p += 1;   // GML's buffer_string NUL
        if (utf8Decoder) return utf8Decoder.decode(b);
        var s = ''; for (var i = 0; i < b.length; i++) s += String.fromCharCode(b[i]); return s;
    };

    function ByteSink() { this.bytes = []; }
    ByteSink.prototype.u8 = function (x) { this.bytes.push(x & 255); };
    ByteSink.prototype.u16 = function (x) { this.bytes.push(x & 255, (x >>> 8) & 255); };
    ByteSink.prototype.u32 = function (x) { this.bytes.push(x & 255, (x >>> 8) & 255, (x >>> 16) & 255, (x >>> 24) & 255); };
    ByteSink.prototype.s32 = function (x) { this.u32(x | 0); };
    ByteSink.prototype.bool = function (x) { this.bytes.push(x ? 1 : 0); };
    ByteSink.prototype.u64 = function (h) { this.u32(h.lo); this.u32(h.hi); };
    ByteSink.prototype.str = function (s) {
        s = (s === undefined || s === null) ? '' : String(s);
        var enc;
        if (utf8Encoder) enc = utf8Encoder.encode(s);
        else { enc = []; for (var i = 0; i < s.length; i++) enc.push(s.charCodeAt(i) & 127); }
        this.u32(enc.length);
        for (var j = 0; j < enc.length; j++) this.bytes.push(enc[j]);
        this.bytes.push(0);
    };

    function writeOut(sink, ab) {
        var u8 = bytesOf(ab);
        if (!u8) return 0;
        var n = Math.min(sink.bytes.length, u8.length);
        for (var i = 0; i < n; i++) u8[i] = sink.bytes[i];
        return 0;
    }

    function encodeEndpoint(s, e) {
        s.s32(e.address); s.s32(e.number); s.bool(e.is_in); s.s32(e.transfer_type); s.s32(e.max_packet_size);
        s.s32(e.interval);
    }
    function encodeInterface(s, i) {
        s.s32(i.number); s.s32(i.alternate_setting); s.s32(i.class_code); s.s32(i.subclass_code); s.s32(i.protocol_code);
        s.str(i.name);
        s.u32(i.endpoints.length);
        for (var k = 0; k < i.endpoints.length; k++) encodeEndpoint(s, i.endpoints[k]);
    }
    function encodeConfiguration(s, c) {
        s.s32(c.value); s.str(c.name); s.s32(c.attributes); s.s32(c.max_power_ma);
        s.u32(c.interfaces.length);
        for (var k = 0; k < c.interfaces.length; k++) encodeInterface(s, c.interfaces[k]);
    }
    function encodeInfo(s, d) {
        s.str(d.path); s.s32(d.vendor_id); s.s32(d.product_id); s.s32(d.class_code); s.s32(d.subclass_code);
        s.s32(d.protocol_code); s.s32(d.usb_version); s.s32(d.release_number); s.str(d.manufacturer); s.str(d.product);
        s.str(d.serial_number); s.s32(d.bus_number); s.s32(d.address); s.s32(d.bus_speed); s.s32(d.max_packet_size0);
        s.s32(d.active_configuration);
        s.u32(d.configurations.length);
        for (var k = 0; k < d.configurations.length; k++) encodeConfiguration(s, d.configurations[k]);
        s.bool(d.has_access);
    }
    function encodeEvent(s, e) {
        s.s32(e.type); s.s32(e.handle); s.s32(e.error || 0); s.str(e.message || '');
        if (e.device) { s.bool(true); encodeInfo(s, e.device); } else s.bool(false);
    }
    function encodeAccess(s, r) {
        s.bool(r.success); s.s32(r.error); s.str(r.message);
        s.u32(r.devices.length);
        for (var i = 0; i < r.devices.length; i++) encodeInfo(s, r.devices[i]);
    }
    function encodeResult(s, r) {
        s.s32(r.transfer_id); s.s32(r.handle); s.s32(r.transfer_type); s.s32(r.endpoint); s.s32(r.error);
        s.str(r.message || ''); s.s32(r.length); s.s32(r.offset); s.s32(r.requested);
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Callback queue (same packets as gm::runtime::DispatchQueue)
    // -----------------------------------------------------------------------------------------------------------------

    var queue = [];

    function GMFunction(handle) { this.h = handle; this.released = false; }
    // One struct argument: u64 handle, u8 Execute(1), array(254) u16 1, typed struct(249) u32 codec, fields
    GMFunction.prototype.call = function (codec, encode, value) {
        if (this.released) return;
        var s = new ByteSink();
        s.u64(this.h); s.u8(1);
        s.u8(254); s.u16(1);
        s.u8(249); s.u32(codec);
        encode(s, value);
        queue.push(s.bytes);
    };
    // GML counts a reference for every time it handed a function over: each one is released exactly once
    GMFunction.prototype.release = function () {
        if (this.released) return;
        this.released = true;
        var s = new ByteSink();
        s.u64(this.h); s.u8(2);
        queue.push(s.bytes);
    };

    function invocationHandler(ab, len) {
        if (queue.length === 0) return 0;
        var count = 0, need = 3, i, j;
        while (count < queue.length && count < 65535 && need + queue[count].length <= len) { need += queue[count].length; count++; }
        if (count === 0) return -(3 + queue[0].length);   // the dispatcher grows its buffer and asks again
        var u8 = bytesOf(ab);
        u8[0] = 254; u8[1] = count & 255; u8[2] = (count >>> 8) & 255;
        var p = 3;
        for (i = 0; i < count; i++) {
            var b = queue[i];
            for (j = 0; j < b.length; j++) u8[p++] = b[j];
        }
        queue.splice(0, count);   // whatever did not fit goes next frame
        return need;
    }

    // Buffers queued by the wrappers (__GMUSB_queue_buffer) for the next call that takes one
    var bufferQueue = [];
    function takeBuffer() {
        var b = bufferQueue.shift();
        return b ? b : { u8: null, size: 0 };
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Mock device (?usb_mock=1): a WebUSB-shaped object for tests without hardware
    // -----------------------------------------------------------------------------------------------------------------

    function makeMock() {
        var strings = { 1: 'GMUSB', 2: 'Mock loopback', 3: 'MOCK0001' };
        var deviceDesc = [18, 1, 0x00, 0x02, 0, 0, 0, 64, 0x09, 0x12, 0x01, 0x00, 0x00, 0x01, 1, 2, 3, 1];
        var configDesc = [9, 2, 32, 0, 1, 1, 0, 0x80, 50,
                          9, 4, 0, 0, 2, 0xFF, 0, 0, 0,
                          7, 5, 0x81, 2, 64, 0, 0,
                          7, 5, 0x01, 2, 64, 0, 0];
        var eps = [{ endpointNumber: 1, direction: 'in', type: 'bulk', packetSize: 64 },
                   { endpointNumber: 1, direction: 'out', type: 'bulk', packetSize: 64 }];
        var alt = { alternateSetting: 0, interfaceClass: 0xFF, interfaceSubclass: 0, interfaceProtocol: 0,
                    interfaceName: null, endpoints: eps };
        var itf = { interfaceNumber: 0, alternate: alt, alternates: [alt], claimed: false };
        var cfg = { configurationValue: 1, configurationName: null, interfaces: [itf] };
        var loop = [], waiting = [];
        function stringDesc(index) {
            if (index === 0) return [4, 3, 0x09, 0x04];
            var t = strings[index];
            if (!t) return null;
            var out = [2 + t.length * 2, 3];
            for (var i = 0; i < t.length; i++) out.push(t.charCodeAt(i) & 255, t.charCodeAt(i) >> 8);
            return out;
        }
        function ok(bytes, length) {
            var b = new Uint8Array(bytes.slice(0, length));
            return Promise.resolve({ status: 'ok', data: new DataView(b.buffer) });
        }
        function domError(name, message) {
            var e = new Error(message); e.name = name; return e;
        }
        function feed() {
            while (loop.length && waiting.length) {
                var w = waiting.shift();
                var chunk = loop.shift();
                var b = new Uint8Array(chunk.slice(0, w.length));
                w.resolve({ status: 'ok', data: new DataView(b.buffer) });
            }
        }
        var dev = {
            vendorId: 0x1209, productId: 0x0001, deviceClass: 0, deviceSubclass: 0, deviceProtocol: 0,
            usbVersionMajor: 2, usbVersionMinor: 0, usbVersionSubminor: 0,
            deviceVersionMajor: 1, deviceVersionMinor: 0, deviceVersionSubminor: 0,
            manufacturerName: strings[1], productName: strings[2], serialNumber: strings[3],
            configurations: [cfg], configuration: cfg, opened: false,
            open: function () { dev.opened = true; return Promise.resolve(); },
            close: function () {
                dev.opened = false; itf.claimed = false;
                var w = waiting; waiting = [];
                for (var i = 0; i < w.length; i++) w[i].reject(domError('AbortError', 'The transfer was cancelled.'));
                return Promise.resolve();
            },
            selectConfiguration: function (v) {
                return v === 1 ? Promise.resolve() : Promise.reject(domError('NotFoundError', 'The configuration value provided is not supported by the device.'));
            },
            claimInterface: function (n) {
                if (n !== 0) return Promise.reject(domError('NotFoundError', 'The interface number provided is not supported by the device in its current configuration.'));
                itf.claimed = true; return Promise.resolve();
            },
            releaseInterface: function (n) {
                if (n !== 0) return Promise.resolve();
                itf.claimed = false;   // like Chromium: the interface's transfers end with it
                var w = waiting; waiting = [];
                for (var i = 0; i < w.length; i++) w[i].reject(domError('AbortError', 'The transfer was cancelled.'));
                return Promise.resolve();
            },
            selectAlternateInterface: function (n, a) {
                return (n === 0 && a === 0) ? Promise.resolve() : Promise.reject(domError('NotFoundError', 'The alternate setting provided is not supported by the device in its current configuration.'));
            },
            controlTransferIn: function (setup, length) {
                if (!dev.opened) return Promise.reject(domError('InvalidStateError', 'The device must be opened first.'));
                if (setup.requestType === 'standard' && setup.request === 6) {
                    var type = setup.value >> 8, index = setup.value & 255;
                    if (type === 1) return ok(deviceDesc, length);
                    if (type === 2) return ok(configDesc, length);
                    if (type === 3) { var sd = stringDesc(index); if (sd) return ok(sd, length); }
                    return Promise.resolve({ status: 'stall', data: new DataView(new ArrayBuffer(0)) });
                }
                if (setup.requestType === 'standard' && setup.request === 0) return ok([0, 0], length);
                if (setup.requestType === 'standard' && setup.request === 8) return ok([1], length);
                return Promise.resolve({ status: 'stall', data: new DataView(new ArrayBuffer(0)) });
            },
            controlTransferOut: function (setup, data) {
                if (!dev.opened) return Promise.reject(domError('InvalidStateError', 'The device must be opened first.'));
                return Promise.resolve({ status: 'ok', bytesWritten: data ? data.byteLength : 0 });
            },
            transferIn: function (ep, length) {
                if (!dev.opened || !itf.claimed || ep !== 1) return Promise.reject(domError('InvalidStateError', 'The specified endpoint is not part of a claimed and selected alternate interface.'));
                return new Promise(function (resolve, reject) { waiting.push({ length: length, resolve: resolve, reject: reject }); feed(); });
            },
            transferOut: function (ep, data) {
                if (!dev.opened || !itf.claimed || ep !== 1) return Promise.reject(domError('InvalidStateError', 'The specified endpoint is not part of a claimed and selected alternate interface.'));
                var b = Array.prototype.slice.call(new Uint8Array(data.buffer || data, data.byteOffset || 0, data.byteLength));
                loop.push(b); feed();
                return Promise.resolve({ status: 'ok', bytesWritten: b.length });
            },
            clearHalt: function () { return Promise.resolve(); },
            reset: function () { return Promise.resolve(); }
        };
        var allowed = true;   // as if the player had picked it on an earlier visit
        var listeners = { connect: [], disconnect: [] };
        return {
            getDevices: function () { return Promise.resolve(allowed ? [dev] : []); },
            requestDevice: function () {
                var active = typeof navigator !== 'undefined' && navigator.userActivation && navigator.userActivation.isActive;
                if (!active) return Promise.reject(domError('SecurityError', 'Must be handling a user gesture to show a permission request.'));
                allowed = true;
                return Promise.resolve(dev);
            },
            addEventListener: function (type, fn) { if (listeners[type]) listeners[type].push(fn); },
            // for tests: GMUSB_state.mock.unplug() / .plug()
            unplug: function () { for (var i = 0; i < listeners.disconnect.length; i++) listeners.disconnect[i]({ device: dev }); },
            plug: function () { for (var i = 0; i < listeners.connect.length; i++) listeners.connect[i]({ device: dev }); }
        };
    }

    // -----------------------------------------------------------------------------------------------------------------
    // State
    // -----------------------------------------------------------------------------------------------------------------

    var st = {
        initialized: false,
        lastError: '',
        devices: [],          // { dev: USBDevice, id, info } for every device the page may use
        nextDeviceId: 1,
        handles: {},          // handle -> handle state
        nextHandle: 1,
        pending: {},          // transfer id -> pending transfer
        nextTransfer: 1,
        watch: null,          // GMFunction
        accessWaiting: false,
        mock: null
    };
    GMUSB_state = st;

    function setError(msg) { st.lastError = msg; }
    function fail(code, msg) { setError(msg); return code; }

    try {
        if (typeof location !== 'undefined' && /[?&]usb_mock=1(&|$)/.test(location.search)) st.mock = makeMock();
    } catch (e) { /* no location */ }

    function usb() {
        if (st.mock) return st.mock;
        return (typeof navigator !== 'undefined' && navigator.usb) ? navigator.usb : null;
    }
    function supported() { return !!usb() && (typeof window === 'undefined' || window.isSecureContext !== false || !!st.mock); }

    function errorOf(err) {
        var name = err && err.name;
        if (name === 'NotFoundError') return DISCONNECTED;
        if (name === 'SecurityError' || name === 'NotAllowedError') return ACCESS_DENIED;
        if (name === 'AbortError') return CANCELLED;
        if (name === 'InvalidStateError') return NOT_READY;
        if (name === 'InvalidAccessError' || name === 'TypeError' || name === 'DataError') return INVALID_ARGUMENT;
        return IO_FAILED;
    }
    function messageOf(err) { return err ? ((err.name ? err.name + ': ' : '') + (err.message || String(err))) : 'unknown error'; }

    // -----------------------------------------------------------------------------------------------------------------
    // Devices
    // -----------------------------------------------------------------------------------------------------------------

    function entryFor(dev) {
        for (var i = 0; i < st.devices.length; i++) if (st.devices[i].dev === dev) return st.devices[i];
        return null;
    }
    function entryByPath(path) {
        for (var i = 0; i < st.devices.length; i++) if (st.devices[i].info.path === path) return st.devices[i];
        return null;
    }

    var TYPES = { bulk: T_BULK, interrupt: T_INTERRUPT, isochronous: T_ISO };

    function describeConfig(c) {
        var itfs = [];
        for (var i = 0; i < c.interfaces.length; i++) {
            var it = c.interfaces[i];
            var alts = it.alternates || [it.alternate];
            for (var a = 0; a < alts.length; a++) {
                var alt = alts[a];
                if (!alt) continue;
                var eps = [];
                for (var e = 0; e < alt.endpoints.length; e++) {
                    var ep = alt.endpoints[e];
                    var addr = (ep.endpointNumber & 15) | (ep.direction === 'in' ? 0x80 : 0);
                    eps.push({ address: addr, number: ep.endpointNumber & 15, is_in: ep.direction === 'in',
                               transfer_type: TYPES[ep.type] !== undefined ? TYPES[ep.type] : T_BULK,
                               max_packet_size: ep.packetSize | 0, interval: 0 });
                }
                itfs.push({ number: it.interfaceNumber | 0, alternate_setting: alt.alternateSetting | 0,
                            class_code: alt.interfaceClass | 0, subclass_code: alt.interfaceSubclass | 0,
                            protocol_code: alt.interfaceProtocol | 0, name: alt.interfaceName || '', endpoints: eps });
            }
        }
        // WebUSB does not give bmAttributes / bMaxPower
        return { value: c.configurationValue | 0, name: c.configurationName || '', attributes: 0x80, max_power_ma: 0,
                 interfaces: itfs };
    }

    function makeInfo(dev, id) {
        var configs = [];
        var list = dev.configurations || [];
        for (var i = 0; i < list.length; i++) configs.push(describeConfig(list[i]));
        function bcd(major, minor, sub) { return ((major & 255) << 8) | ((minor & 15) << 4) | (sub & 15); }
        return {
            path: 'webusb:' + id, vendor_id: dev.vendorId | 0, product_id: dev.productId | 0,
            class_code: dev.deviceClass | 0, subclass_code: dev.deviceSubclass | 0, protocol_code: dev.deviceProtocol | 0,
            usb_version: bcd(dev.usbVersionMajor, dev.usbVersionMinor, dev.usbVersionSubminor),
            release_number: bcd(dev.deviceVersionMajor, dev.deviceVersionMinor, dev.deviceVersionSubminor),
            manufacturer: dev.manufacturerName || '', product: dev.productName || '', serial_number: dev.serialNumber || '',
            bus_number: -1, address: -1, bus_speed: 0, max_packet_size0: 0,
            active_configuration: dev.configuration ? (dev.configuration.configurationValue | 0) : 0,
            configurations: configs, has_access: true
        };
    }

    function addDevice(dev) {
        var e = entryFor(dev);
        if (e) return e;
        e = { dev: dev, id: st.nextDeviceId++, info: null };
        e.info = makeInfo(dev, e.id);
        st.devices.push(e);
        return e;
    }
    function freshInfo(e) { e.info = makeInfo(e.dev, e.id); return e.info; }

    function handlesOf(entry) {
        var out = [];
        for (var k in st.handles) if (st.handles[k].entry === entry) out.push(st.handles[k]);
        return out;
    }

    function refresh(done) {
        var u = usb();
        if (!u) { if (done) done(); return; }
        u.getDevices().then(function (list) {
            for (var i = 0; i < list.length; i++) addDevice(list[i]);
            // forget devices the browser no longer lists (permission revoked), unless a handle still uses them
            st.devices = st.devices.filter(function (e) { return list.indexOf(e.dev) >= 0 || handlesOf(e).length > 0; });
            if (done) done();
        }, function (err) {
            setError('getDevices failed: ' + messageOf(err));
            if (done) done();
        });
    }

    function init() {
        if (st.initialized) return;
        st.initialized = true;
        var u = usb();
        if (!u) return;
        u.addEventListener('connect', function (ev) {
            var e = addDevice(ev.device);
            if (st.watch) st.watch.call(CODEC_EVENT, encodeEvent, { type: EV_ADDED, handle: 0, device: freshInfo(e) });
        });
        u.addEventListener('disconnect', function (ev) {
            var e = entryFor(ev.device);
            if (!e) return;
            var hs = handlesOf(e);
            for (var i = 0; i < hs.length; i++) markGone(hs[i], 'the device was disconnected');
            if (st.watch) st.watch.call(CODEC_EVENT, encodeEvent, { type: EV_REMOVED, handle: 0, device: e.info });
            if (hs.length === 0) st.devices.splice(st.devices.indexOf(e), 1);
        });
        refresh();
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Handles
    // -----------------------------------------------------------------------------------------------------------------

    function getHandle(h, fn) {
        var x = st.handles[h | 0];
        if (!x) setError(fn + ': invalid handle ' + h);
        return x || null;
    }

    function post(x, e) { if (x.cb && !x.closed) x.cb.call(CODEC_EVENT, encodeEvent, e); }

    function finishPending(p, error, message, length) {
        if (p.done) return;
        p.done = true;
        if (p.timer) clearTimeout(p.timer);
        delete st.pending[p.id];
        if (error !== OK) setError(message);
        p.cb.call(CODEC_RESULT, encodeResult, {
            transfer_id: p.id, handle: p.handle, transfer_type: p.type, endpoint: p.endpoint, error: error,
            message: message || '', length: length | 0, offset: p.offset, requested: p.requested });
        p.cb.release();
    }

    function pendingOf(x) {
        var out = [];
        for (var k in st.pending) if (st.pending[k].handle === x.handle) out.push(st.pending[k]);
        return out;
    }

    function markGone(x, why) {
        if (x.gone) return;
        x.gone = true;
        var ps = pendingOf(x);
        for (var i = 0; i < ps.length; i++) finishPending(ps[i], DISCONNECTED, why, 0);
        setError(why);
        post(x, { type: EV_CLOSED, handle: x.handle, error: DISCONNECTED, message: why });
    }

    // Runs step (returns a promise) after everything queued before it on this handle; a failure is an Error event.
    function enqueue(x, what, step) {
        x.chain = x.chain.then(function () {
            if (x.closed || x.gone) return;
            return step();
        }).then(null, function (err) {
            var code = errorOf(err), msg = what + ': ' + messageOf(err);
            setError(msg);
            post(x, { type: EV_ERROR, handle: x.handle, error: code, message: msg });
        });
    }

    function openEntry(entry, cb, fn) {
        if (handlesOf(entry).length > 0) {
            cb.release();
            return fail(BUSY, fn + ': ' + entry.info.path + ' is already open in this page');
        }
        var x = { handle: st.nextHandle++, entry: entry, cb: cb, opened: false, gone: false, closed: false,
                  claimed: {}, chain: null, lastTransferred: 0 };
        st.handles[x.handle] = x;
        var dev = entry.dev;
        x.chain = Promise.resolve().then(function () {
            return dev.opened ? null : dev.open();
        }).then(function () {
            // a device in the unconfigured state: take its first configuration, as the desktop OSes do
            if (!dev.configuration && dev.configurations && dev.configurations.length)
                return dev.selectConfiguration(dev.configurations[0].configurationValue);
        }).then(function () {
            if (x.closed) return;
            x.opened = true;
            post(x, { type: EV_OPENED, handle: x.handle, error: OK, message: '', device: freshInfo(entry) });
        }, function (err) {
            var code = errorOf(err) === ACCESS_DENIED ? ACCESS_DENIED : OPEN_FAILED;
            var msg = fn + ': ' + messageOf(err);
            setError(msg);
            x.gone = true;
            post(x, { type: EV_CLOSED, handle: x.handle, error: code, message: msg });
        });
        return x.handle;
    }

    function closeHandle(x) {
        x.closed = true;
        var ps = pendingOf(x);
        for (var i = 0; i < ps.length; i++) finishPending(ps[i], CANCELLED, 'usb_close cancelled the transfer', 0);
        var dev = x.entry.dev;
        var claimed = Object.keys(x.claimed);
        x.chain.then(function () {
            var p = Promise.resolve();
            claimed.forEach(function (n) { p = p.then(function () { return dev.releaseInterface(+n); }).then(null, function () {}); });
            return p.then(function () { return dev.opened ? dev.close() : null; });
        }).then(null, function () {});
        if (x.cb) { x.cb.release(); x.cb = null; }
    }

    function spanOk(b, offset, length, fn) {
        if (!b.u8 || offset < 0 || length < 0 || offset + length > b.size) {
            setError(fn + ': offset ' + offset + ' + length ' + length + ' is outside the buffer (' + b.size + ' bytes)');
            return false;
        }
        return true;
    }

    function findEndpoint(x, address) {
        var cfg = x.entry.dev.configuration;
        if (!cfg) return null;
        for (var i = 0; i < cfg.interfaces.length; i++) {
            var it = cfg.interfaces[i];
            if (!x.claimed[it.interfaceNumber]) continue;
            var alt = it.alternate || (it.alternates && it.alternates[0]);
            if (!alt) continue;
            for (var e = 0; e < alt.endpoints.length; e++) {
                var ep = alt.endpoints[e];
                if (((ep.endpointNumber & 15) | (ep.direction === 'in' ? 0x80 : 0)) === address) return ep;
            }
        }
        return null;
    }

    function findInterface(x, number) {
        var cfg = x.entry.dev.configuration;
        if (!cfg) return null;
        for (var i = 0; i < cfg.interfaces.length; i++) if (cfg.interfaces[i].interfaceNumber === number) return cfg.interfaces[i];
        return null;
    }

    var KINDS = ['standard', 'class', 'vendor'];
    var RECIPIENTS = ['device', 'interface', 'endpoint', 'other'];

    function controlArgsBad(fn, rt, req, value, index, length, timeout) {
        if (rt < 0 || rt > 255 || req < 0 || req > 255 || value < 0 || value > 0xFFFF || index < 0 || index > 0xFFFF
            || length > 0xFFFF || timeout < 0) {
            setError(fn + ': request_type / request must be 0-255, value / index / length 0-65535, timeout_ms >= 0');
            return true;
        }
        if (((rt >> 5) & 3) === 3 || (rt & 31) > 3) {
            setError(fn + ': request_type 0x' + rt.toString(16) + ' has a reserved kind or recipient');
            return true;
        }
        return false;
    }

    function startPending(x, type, endpoint, b, offset, length, timeout, cb) {
        var p = { id: st.nextTransfer++, handle: x.handle, type: type, endpoint: endpoint, offset: offset,
                  requested: length, cb: cb, done: false, timer: null, u8: b.u8 };
        st.pending[p.id] = p;
        if (timeout > 0) p.timer = setTimeout(function () {
            finishPending(p, TIMEOUT, 'the transfer timed out after ' + timeout + ' ms', 0);
        }, timeout);
        return p;
    }

    function landIn(p, result) {
        if (p.done) return;   // cancelled or timed out: WebUSB still ran it, its bytes are dropped
        if (result.status === 'stall') return finishPending(p, STALL, 'the device stalled the request', 0);
        var data = result.data, n = 0;
        if (data) {
            n = Math.min(data.byteLength, p.requested);
            var src = new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
            for (var i = 0; i < n; i++) p.u8[p.offset + i] = src[i];
        }
        if (result.status === 'babble') return finishPending(p, OVERFLOW, 'the device sent more than asked for', n);
        finishPending(p, OK, '', n);
    }
    function landOut(p, result) {
        if (p.done) return;
        if (result.status === 'stall') return finishPending(p, STALL, 'the device stalled the request', 0);
        finishPending(p, OK, '', result.bytesWritten | 0);
    }
    function landError(p, err) {
        if (p.done) return;
        finishPending(p, errorOf(err), messageOf(err), 0);
    }

    function reject(cb, h, type, endpoint, offset, length, code) {
        cb.call(CODEC_RESULT, encodeResult, { transfer_id: 0, handle: h | 0, transfer_type: type, endpoint: endpoint | 0,
            error: code, message: st.lastError, length: 0, offset: offset | 0, requested: length | 0 });
        cb.release();
        return code;
    }

    function shutdown() {
        for (var k in st.handles) closeHandle(st.handles[k]);
        st.handles = {};
        for (var t in st.pending) finishPending(st.pending[t], CANCELLED, 'usb_shutdown cancelled the transfer', 0);
        if (st.watch) { st.watch.release(); st.watch = null; }
        bufferQueue = [];
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Exports (window.__EXT_NATIVE__*: the external names in GMUSB.yy)
    // -----------------------------------------------------------------------------------------------------------------

    window.__EXT_NATIVE__GMUSB_invocation_handler = function (ab, len) { init(); return invocationHandler(ab, len); };

    window.__EXT_NATIVE__GMUSB_queue_buffer = function (ab, size) {
        var u8 = bytesOf(ab);
        bufferQueue.push({ u8: u8, size: Math.min(size | 0, u8 ? u8.length : 0) });
        return 0;
    };

    window.__EXT_NATIVE__usb_get_version = function () { init(); return VERSION + (st.mock ? ' [mock]' : ''); };
    window.__EXT_NATIVE__usb_last_error = function () { return st.lastError; };
    window.__EXT_NATIVE__usb_is_supported = function () { init(); return supported() ? 1 : 0; };
    window.__EXT_NATIVE__usb_shutdown = function () { shutdown(); return 0; };
    window.__EXT_NATIVE__usb_get_open_count = function () { return Object.keys(st.handles).length; };
    window.__EXT_NATIVE__usb_get_pending_count = function () { return Object.keys(st.pending).length; };
    window.__EXT_NATIVE__usb_set_log_level = function (level) {
        level = level | 0;
        return (level < 0 || level > 4) ? fail(INVALID_ARGUMENT, 'usb_set_log_level: level must be 0-4') : OK;
    };

    // ---- finding devices

    window.__EXT_NATIVE__usb_enumerate = function (ab, len, rab, rlen) {
        init();
        var r = new Reader(ab, len);
        var vid = r.s32(), pid = r.s32();
        var s = new ByteSink();
        if (vid < 0 || vid > 0xFFFF || pid < 0 || pid > 0xFFFF) {
            setError('usb_enumerate: vendor_id / product_id must be 0-65535');
            s.u32(0);
            return writeOut(s, rab);
        }
        refresh();   // picks up devices allowed since the last call (the result shows next time)
        var list = st.devices.filter(function (e) {
            return (vid === 0 || e.info.vendor_id === vid) && (pid === 0 || e.info.product_id === pid);
        });
        s.u32(list.length);
        for (var i = 0; i < list.length; i++) encodeInfo(s, freshInfo(list[i]));
        return writeOut(s, rab);
    };

    window.__EXT_NATIVE__usb_watch = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var cb = new GMFunction(r.u64());
        var interval = r.s32();
        if (interval !== 0 && (interval < 100 || interval > 10000)) {
            cb.release();
            return fail(INVALID_ARGUMENT, 'usb_watch: interval_ms must be 100-10000 (0 = 500)');
        }
        if (!supported()) { cb.release(); return fail(UNSUPPORTED, 'usb_watch: this browser has no WebUSB'); }
        if (st.watch) st.watch.release();
        st.watch = cb;   // the browser's connect / disconnect events: the interval is not used
        return OK;
    };

    window.__EXT_NATIVE__usb_unwatch = function () {
        if (st.watch) { st.watch.release(); st.watch = null; }
        return OK;
    };

    window.__EXT_NATIVE__usb_request_access = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var vid = r.s32(), pid = r.s32(), cls = r.s32();
        var cb = new GMFunction(r.u64());
        var answer = function (success, error, message) {
            if (!success) setError(message);
            var devs = st.devices.filter(function (e) {
                return (vid === 0 || e.info.vendor_id === vid) && (pid === 0 || e.info.product_id === pid);
            }).map(function (e) { return freshInfo(e); });
            cb.call(CODEC_ACCESS, encodeAccess, { success: success, error: error, message: message, devices: devs });
            cb.release();
        };
        var u = usb();
        if (!u || !supported()) {
            answer(false, UNSUPPORTED, 'usb_request_access: this browser has no WebUSB (Chrome / Edge / Opera, https)');
            return UNSUPPORTED;
        }
        if (st.accessWaiting) {
            answer(false, BUSY, 'usb_request_access: the chooser is already open');
            return BUSY;
        }
        var filter = {};
        if (vid > 0) { filter.vendorId = vid; if (pid > 0) filter.productId = pid; }
        if (cls >= 0) filter.classCode = cls;
        st.accessWaiting = true;
        var chosen;
        try {
            chosen = u.requestDevice({ filters: [filter] });
        } catch (e) {
            chosen = Promise.reject(e);
        }
        chosen.then(function (dev) {
            addDevice(dev);
            refresh(function () { st.accessWaiting = false; answer(true, OK, ''); });
        }, function (err) {
            st.accessWaiting = false;
            var name = err && err.name;
            if (name === 'NotFoundError') answer(false, ACCESS_DENIED, 'the player closed the chooser without picking a device');
            else if (name === 'SecurityError') answer(false, ACCESS_DENIED, 'usb_request_access must run from a click or key press (' + messageOf(err) + ')');
            else answer(false, errorOf(err), 'usb_request_access: ' + messageOf(err));
        });
        return OK;
    };

    window.__EXT_NATIVE__usb_has_access = function (path) {
        init();
        return entryByPath(String(path)) ? 1 : 0;
    };

    // ---- opening and closing

    window.__EXT_NATIVE__usb_open = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var vid = r.s32(), pid = r.s32(), serial = r.str();
        var cb = new GMFunction(r.u64());
        if (vid < 0 || vid > 0xFFFF || pid < 0 || pid > 0xFFFF) { cb.release(); return fail(INVALID_ARGUMENT, 'usb_open: vendor_id / product_id must be 0-65535'); }
        for (var i = 0; i < st.devices.length; i++) {
            var e = st.devices[i];
            if ((vid === 0 || e.info.vendor_id === vid) && (pid === 0 || e.info.product_id === pid)
                && (serial === '' || e.info.serial_number === serial) && handlesOf(e).length === 0)
                return openEntry(e, cb, 'usb_open');
        }
        cb.release();
        var hex = function (v) { return ('000' + v.toString(16).toUpperCase()).slice(-4); };
        return fail(NOT_FOUND, 'usb_open: no allowed device ' + hex(vid) + ':' + hex(pid) + (serial ? ' with serial ' + serial : '')
            + ' (the player picks devices with usb_request_access)');
    };

    window.__EXT_NATIVE__usb_open_path = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var path = r.str();
        var cb = new GMFunction(r.u64());
        if (path === '') { cb.release(); return fail(INVALID_ARGUMENT, 'usb_open_path: empty path'); }
        var e = entryByPath(path);
        if (!e) { cb.release(); return fail(NOT_FOUND, 'usb_open_path: no allowed device at ' + path); }
        return openEntry(e, cb, 'usb_open_path');
    };

    window.__EXT_NATIVE__usb_close = function (h) {
        var x = getHandle(h, 'usb_close');
        if (!x) return INVALID_HANDLE;
        delete st.handles[x.handle];
        closeHandle(x);
        return OK;
    };

    window.__EXT_NATIVE__usb_is_open = function (h) {
        var x = st.handles[h | 0];
        return (x && x.opened && !x.gone) ? 1 : 0;
    };

    window.__EXT_NATIVE__usb_get_device_info = function (h, rab, rlen) {
        var x = getHandle(h, 'usb_get_device_info');
        var s = new ByteSink();
        if (x) { s.bool(true); encodeInfo(s, freshInfo(x.entry)); } else s.bool(false);
        return writeOut(s, rab);
    };

    window.__EXT_NATIVE__usb_get_string_descriptor = function (h, index) {
        if (getHandle(h, 'usb_get_string_descriptor'))
            setError('usb_get_string_descriptor: WebUSB has no synchronous requests (usb_control_transfer_async GET_DESCRIPTOR string)');
        return '';
    };

    // ---- configurations and interfaces

    window.__EXT_NATIVE__usb_get_configuration = function (h) {
        var x = getHandle(h, 'usb_get_configuration');
        if (!x) return INVALID_HANDLE;
        var c = x.entry.dev.configuration;
        return c ? (c.configurationValue | 0) : 0;
    };

    window.__EXT_NATIVE__usb_set_configuration = function (h, value) {
        var x = getHandle(h, 'usb_set_configuration');
        if (!x) return INVALID_HANDLE;
        value = value | 0;
        var list = x.entry.dev.configurations || [];
        var found = false;
        for (var i = 0; i < list.length; i++) if (list[i].configurationValue === value) found = true;
        if (!found) return fail(NOT_FOUND, 'usb_set_configuration: the device has no configuration ' + value);
        if (Object.keys(x.claimed).length) return fail(BUSY, 'usb_set_configuration: release the claimed interfaces first');
        enqueue(x, 'usb_set_configuration', function () { return x.entry.dev.selectConfiguration(value); });
        return OK;
    };

    window.__EXT_NATIVE__usb_claim_interface = function (h, n) {
        var x = getHandle(h, 'usb_claim_interface');
        if (!x) return INVALID_HANDLE;
        n = n | 0;
        if (x.gone) return fail(DISCONNECTED, 'usb_claim_interface: the device was disconnected');
        var dev = x.entry.dev;
        if (x.entry.dev.configuration && !findInterface(x, n))
            return fail(NOT_FOUND, 'usb_claim_interface: the device has no interface ' + n);
        x.claimed[n] = true;
        enqueue(x, 'usb_claim_interface(' + n + ')', function () {
            return dev.claimInterface(n).then(null, function (err) { delete x.claimed[n]; throw err; });
        });
        return OK;
    };

    window.__EXT_NATIVE__usb_release_interface = function (h, n) {
        var x = getHandle(h, 'usb_release_interface');
        if (!x) return INVALID_HANDLE;
        n = n | 0;
        if (!x.claimed[n]) return fail(NOT_FOUND, 'usb_release_interface: interface ' + n + ' is not claimed');
        delete x.claimed[n];
        var dev = x.entry.dev;
        enqueue(x, 'usb_release_interface(' + n + ')', function () { return dev.releaseInterface(n); });
        return OK;
    };

    window.__EXT_NATIVE__usb_set_interface_alt_setting = function (h, n, alt) {
        var x = getHandle(h, 'usb_set_interface_alt_setting');
        if (!x) return INVALID_HANDLE;
        n = n | 0; alt = alt | 0;
        if (!x.claimed[n]) return fail(NOT_FOUND, 'usb_set_interface_alt_setting: claim interface ' + n + ' first');
        var it = findInterface(x, n), ok = false;
        if (it) for (var a = 0; a < (it.alternates || []).length; a++) if (it.alternates[a].alternateSetting === alt) ok = true;
        if (!ok) return fail(NOT_FOUND, 'usb_set_interface_alt_setting: no interface ' + n + ' alt ' + alt);
        var dev = x.entry.dev;
        enqueue(x, 'usb_set_interface_alt_setting', function () { return dev.selectAlternateInterface(n, alt); });
        return OK;
    };

    window.__EXT_NATIVE__usb_kernel_driver_active = function (h, n) {
        getHandle(h, 'usb_kernel_driver_active');
        return 0;
    };
    window.__EXT_NATIVE__usb_detach_kernel_driver = function (h, n) {
        if (!getHandle(h, 'usb_detach_kernel_driver')) return INVALID_HANDLE;
        return fail(UNSUPPORTED, 'usb_detach_kernel_driver: browsers keep their drivers (WebUSB blocks those interfaces)');
    };
    window.__EXT_NATIVE__usb_attach_kernel_driver = function (h, n) {
        if (!getHandle(h, 'usb_attach_kernel_driver')) return INVALID_HANDLE;
        return fail(UNSUPPORTED, 'usb_attach_kernel_driver: browsers keep their drivers');
    };
    window.__EXT_NATIVE__usb_set_auto_detach_kernel_driver = function (h, enable) {
        return getHandle(h, 'usb_set_auto_detach_kernel_driver') ? OK : INVALID_HANDLE;
    };

    // ---- synchronous transfers: not in WebUSB

    function noSync(ab, len, fn) {
        var r = new Reader(ab, len);
        var h = r.s32();
        takeBuffer();
        if (!getHandle(h, fn)) return INVALID_HANDLE;
        return fail(UNSUPPORTED, fn + ': WebUSB has no synchronous transfers (use ' + fn + '_async)');
    }
    window.__EXT_NATIVE__usb_control_transfer = function (ab, len) { return noSync(ab, len, 'usb_control_transfer'); };
    window.__EXT_NATIVE__usb_bulk_transfer = function (ab, len) { return noSync(ab, len, 'usb_bulk_transfer'); };
    window.__EXT_NATIVE__usb_interrupt_transfer = function (ab, len) { return noSync(ab, len, 'usb_interrupt_transfer'); };

    window.__EXT_NATIVE__usb_get_last_transferred = function (h) {
        var x = getHandle(h, 'usb_get_last_transferred');
        return x ? x.lastTransferred : INVALID_HANDLE;
    };

    // ---- asynchronous transfers

    window.__EXT_NATIVE__usb_control_transfer_async = function (ab, len) {
        var fn = 'usb_control_transfer_async';
        var r = new Reader(ab, len);
        var h = r.s32(), rt = r.s32(), req = r.s32(), value = r.s32(), index = r.s32();
        var b = takeBuffer();
        var offset = r.s32(), length = r.s32(), timeout = r.s32();
        var cb = new GMFunction(r.u64());
        var x = getHandle(h, fn);
        if (!x) return reject(cb, h, T_CONTROL, 0, offset, length, INVALID_HANDLE);
        if (x.gone) { setError(fn + ': the device was disconnected'); return reject(cb, h, T_CONTROL, 0, offset, length, DISCONNECTED); }
        if (!spanOk(b, offset, length, fn) || controlArgsBad(fn, rt, req, value, index, length, timeout))
            return reject(cb, h, T_CONTROL, 0, offset, length, INVALID_ARGUMENT);
        var setup = { requestType: KINDS[(rt >> 5) & 3], recipient: RECIPIENTS[rt & 31], request: req, value: value, index: index };
        var isIn = (rt & 0x80) !== 0;
        var out = isIn ? null : b.u8.slice(offset, offset + length);
        var p = startPending(x, T_CONTROL, 0, b, offset, length, timeout, cb);
        var dev = x.entry.dev;
        x.chain.then(function () {
            if (p.done) return;
            return isIn ? dev.controlTransferIn(setup, length).then(function (res) { landIn(p, res); })
                        : dev.controlTransferOut(setup, out).then(function (res) { landOut(p, res); });
        }).then(null, function (err) { landError(p, err); });
        return p.id;
    };

    function endpointAsync(ab, len, type, fn) {
        var r = new Reader(ab, len);
        var h = r.s32(), endpoint = r.s32();
        var b = takeBuffer();
        var offset = r.s32(), length = r.s32(), timeout = r.s32();
        var cb = new GMFunction(r.u64());
        var x = getHandle(h, fn);
        if (!x) return reject(cb, h, type, endpoint, offset, length, INVALID_HANDLE);
        if (x.gone) { setError(fn + ': the device was disconnected'); return reject(cb, h, type, endpoint, offset, length, DISCONNECTED); }
        if (!spanOk(b, offset, length, fn)) return reject(cb, h, type, endpoint, offset, length, INVALID_ARGUMENT);
        if (timeout < 0 || endpoint < 0 || endpoint > 255 || (endpoint & 15) === 0 || (endpoint & 0x70) !== 0) {
            setError(fn + ': bad endpoint address ' + endpoint + ' or timeout_ms < 0');
            return reject(cb, h, type, endpoint, offset, length, INVALID_ARGUMENT);
        }
        if (x.entry.dev.configuration && !findEndpoint(x, endpoint)) {
            setError(fn + ': endpoint 0x' + endpoint.toString(16) + ' is not in a claimed interface');
            return reject(cb, h, type, endpoint, offset, length, NOT_FOUND);
        }
        var isIn = (endpoint & 0x80) !== 0, num = endpoint & 15;
        var out = isIn ? null : b.u8.slice(offset, offset + length);
        var p = startPending(x, type, endpoint, b, offset, length, timeout, cb);
        var dev = x.entry.dev;
        x.chain.then(function () {
            if (p.done) return;
            return isIn ? dev.transferIn(num, length).then(function (res) { landIn(p, res); })
                        : dev.transferOut(num, out).then(function (res) { landOut(p, res); });
        }).then(null, function (err) { landError(p, err); });
        return p.id;
    }
    window.__EXT_NATIVE__usb_bulk_transfer_async = function (ab, len) { return endpointAsync(ab, len, T_BULK, 'usb_bulk_transfer_async'); };
    window.__EXT_NATIVE__usb_interrupt_transfer_async = function (ab, len) { return endpointAsync(ab, len, T_INTERRUPT, 'usb_interrupt_transfer_async'); };

    window.__EXT_NATIVE__usb_cancel_transfer = function (id) {
        var p = st.pending[id | 0];
        if (!p) return fail(INVALID_HANDLE, 'usb_cancel_transfer: no running transfer ' + id);
        // WebUSB has no per-transfer cancel: answer now, drop what the device sends for it later
        finishPending(p, CANCELLED, 'the transfer was cancelled', 0);
        return OK;
    };

    // ---- endpoint and device control

    window.__EXT_NATIVE__usb_clear_halt = function (h, endpoint) {
        var x = getHandle(h, 'usb_clear_halt');
        if (!x) return INVALID_HANDLE;
        endpoint = endpoint | 0;
        if (endpoint < 0 || endpoint > 255 || (endpoint & 15) === 0) return fail(INVALID_ARGUMENT, 'usb_clear_halt: bad endpoint address');
        var dev = x.entry.dev;
        enqueue(x, 'usb_clear_halt', function () { return dev.clearHalt((endpoint & 0x80) ? 'in' : 'out', endpoint & 15); });
        return OK;
    };

    window.__EXT_NATIVE__usb_reset_device = function (h) {
        var x = getHandle(h, 'usb_reset_device');
        if (!x) return INVALID_HANDLE;
        var dev = x.entry.dev;
        enqueue(x, 'usb_reset_device', function () { return dev.reset(); });
        return OK;
    };

    init();
})();
