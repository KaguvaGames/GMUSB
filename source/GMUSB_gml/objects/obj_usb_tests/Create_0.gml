/// Autotest: checks GMUSB without special hardware: version, enumeration (every device's configurations, interfaces
/// and endpoints), hot-plug watcher, access requests, every error path (bad arguments, bad handles, devices that are
/// not there) and that every async call answers its callback exactly once. When some device on the machine can be
/// opened (macOS opens most devices; Linux with a udev rule; Windows a WinUSB device; HTML5 the mock device with
/// ?usb_mock=1) it also runs standard control requests on it (sync and async, GET_DESCRIPTOR device / configuration
/// / strings, GET_STATUS), cancel, and close, without changing the device. Results go to the screen, to the debug
/// output ("GMUSB: ..." lines) and to gmusb_autotest_log.txt in the save folder. The Autotest configuration runs it
/// at start-up, then ends the game on desktop.
#macro USB_LOG_FILE "gmusb_autotest_log.txt"

passed = 0; failed = 0; skipped = 0;
lines = [];
done = false;
step_index = 0;
step_frames = 0;
step_state = {};
started_at = current_time;
platform = usb_demo_platform();
desktop = (platform == "Windows" || platform == "macOS" || platform == "Linux");
web = (platform == "HTML5");
buf = buffer_create(4096, buffer_fixed, 1);
buf2 = buffer_create(4096, buffer_fixed, 1);
small = buffer_create(8, buffer_fixed, 1);

if (file_exists(USB_LOG_FILE)) file_delete(USB_LOG_FILE);

log = function(_s)
{
    show_debug_message("GMUSB: " + _s);
    array_push(lines, _s);
    if (array_length(lines) > 600) array_delete(lines, 0, 1);
    var _f = file_text_open_append(USB_LOG_FILE);
    if (_f >= 0) { file_text_write_string(_f, _s); file_text_writeln(_f); file_text_close(_f); }
};
check = function(_ok, _what)
{
    if (_ok) passed++; else failed++;
    log((_ok ? "PASS " : "FAIL ") + _what + (_ok ? "" : "   [last error: " + string(usb_last_error()) + "]"));
    return _ok;
};
expect = function(_got, _want, _what)
{
    return check(_got == _want, _what + " -> " + usb_demo_error_name(_got) + (_got == _want ? "" : " (expected " + usb_demo_error_name(_want) + ")"));
};
skip = function(_what) { skipped++; log("SKIP " + _what); };
is_boolish = function(_v) { return is_bool(_v) || is_numeric(_v); };

// What the callbacks got
cb = { access: [], watch: [], events: [], results: {}, bad: [] };
on_access = method({ cb: cb }, function(_r) { array_push(cb.access, _r); });
on_watch = method({ cb: cb }, function(_e) { array_push(cb.watch, _e); });
on_event = method({ cb: cb }, function(_e) { array_push(cb.events, _e); });
on_bad = method({ cb: cb }, function(_r) { array_push(cb.bad, _r); });
/// A callback that files its results under _key (an array, to count calls)
on_result = function(_key)
{
    cb.results[$ _key] = [];
    return method({ cb: cb, key: _key }, function(_r) { array_push(cb.results[$ key], _r); });
};
results_of = function(_key) { return cb.results[$ _key] ?? []; };

handle = -1;
device = undefined;       // the UsbDeviceInfo that opened
devices = [];

/// The fields every UsbDeviceInfo must have, with the right types and ranges (and its tree)
check_info = function(_d)
{
    if (!is_struct(_d)) return "not a struct";
    if (!is_string(_d.path) || _d.path == "") return "path";
    if (!is_numeric(_d.vendor_id) || _d.vendor_id < 0 || _d.vendor_id > 0xFFFF) return "vendor_id";
    if (!is_numeric(_d.product_id) || _d.product_id < 0 || _d.product_id > 0xFFFF) return "product_id";
    if (!is_numeric(_d.class_code) || _d.class_code < 0 || _d.class_code > 255) return "class_code";
    if (!is_numeric(_d.subclass_code) || !is_numeric(_d.protocol_code)) return "subclass / protocol";
    if (!is_numeric(_d.usb_version) || !is_numeric(_d.release_number)) return "usb_version / release_number";
    if (!is_string(_d.manufacturer) || !is_string(_d.product) || !is_string(_d.serial_number)) return "strings";
    if (!is_numeric(_d.bus_number) || !is_numeric(_d.address)) return "bus_number / address";
    if (desktop && (_d.bus_number < 0 || _d.address < 0)) return "bus_number / address < 0 on desktop";
    if (!is_numeric(_d.bus_speed) || _d.bus_speed < 0 || _d.bus_speed > 5) return "bus_speed";
    if (!is_numeric(_d.max_packet_size0) || !is_numeric(_d.active_configuration)) return "max_packet_size0 / active_configuration";
    if (!is_boolish(_d.has_access)) return "has_access";
    if (!is_array(_d.configurations)) return "configurations";
    for (var _c = 0; _c < array_length(_d.configurations); _c++)
    {
        var _cfg = _d.configurations[_c];
        if (!is_struct(_cfg) || !is_numeric(_cfg.value) || !is_string(_cfg.name) || !is_numeric(_cfg.attributes)
            || !is_numeric(_cfg.max_power_ma) || _cfg.max_power_ma < 0 || !is_array(_cfg.interfaces)) return "configuration " + string(_c);
        for (var _i = 0; _i < array_length(_cfg.interfaces); _i++)
        {
            var _itf = _cfg.interfaces[_i];
            if (!is_struct(_itf) || !is_numeric(_itf.number) || !is_numeric(_itf.alternate_setting)
                || !is_numeric(_itf.class_code) || !is_numeric(_itf.subclass_code) || !is_numeric(_itf.protocol_code)
                || !is_string(_itf.name) || !is_array(_itf.endpoints)) return "interface " + string(_i);
            for (var _e = 0; _e < array_length(_itf.endpoints); _e++)
            {
                var _ep = _itf.endpoints[_e];
                if (!is_struct(_ep) || !is_numeric(_ep.address) || _ep.number != (_ep.address & 0x0F)
                    || (_ep.is_in ? 1 : 0) != ((_ep.address & 0x80) ? 1 : 0) || !is_numeric(_ep.transfer_type)
                    || _ep.transfer_type < 0 || _ep.transfer_type > 3 || !is_numeric(_ep.max_packet_size)
                    || !is_numeric(_ep.interval)) return "endpoint " + string(_e) + " of interface " + string(_i);
            }
        }
    }
    return "";
};

/// GMUSB's own test device: the virtual one (tools/linux/virtual_usb.py) or the browser's mock
is_test_device = function()
{
    return is_struct(device) && device.vendor_id == 0x1209 && device.product_id == 1 && device.product == "Mock loopback";
};

steps = [];

// 1. library
array_push(steps, function()
{
    log("platform " + platform + ", os_type " + string(os_type) + ", browser " + string(os_browser));
    var _v = usb_get_version();
    if (!check(is_string(_v), "usb_get_version returns a string")) { log("the extension is not loaded here: stopping"); steps = []; return true; }
    log("version: " + _v);
    check(string_pos("GMUSB 1.0.0", _v) == 1, "version starts with GMUSB 1.0.0");
    var _sup = usb_is_supported();
    check(is_boolish(_sup), "usb_is_supported returns a bool");
    if (desktop) check(_sup == true, "usb_is_supported is true on desktop");
    log("supported: " + string(_sup));
    check(is_string(usb_last_error()), "usb_last_error returns a string");
    check(usb_get_open_count() == 0, "no handle open at start");
    check(usb_get_pending_count() == 0, "no transfer running at start");
    expect(usb_set_log_level(0), UsbError.Ok, "usb_set_log_level(0)");
    expect(usb_set_log_level(9), UsbError.InvalidArgument, "usb_set_log_level(9)");
    return true;
});

// 2. enumeration
array_push(steps, function()
{
    var _t0 = get_timer();
    devices = usb_enumerate(0, 0, false);
    var _ms = (get_timer() - _t0) / 1000;
    if (!check(is_array(devices), "usb_enumerate(0, 0, false) returns an array")) { devices = []; return true; }
    log("devices: " + string(array_length(devices)) + " (" + string_format(_ms, 1, 1) + " ms)");
    var _bad = "";
    var _ifaces = 0, _eps = 0;
    for (var _i = 0; _i < array_length(devices); _i++)
    {
        var _d = devices[_i];
        log("  " + usb_demo_device_label(_d) + "  [" + usb_demo_class_name(_d.class_code) + ", " + usb_demo_speed_name(_d.bus_speed)
            + ", " + string(array_length(_d.configurations)) + " config(s)]  path=" + _d.path);
        var _why = check_info(_d);
        if (_why != "" && _bad == "") _bad = usb_demo_device_label(_d) + ": " + _why;
        for (var _c = 0; _c < array_length(_d.configurations); _c++)
            for (var _k = 0; _k < array_length(_d.configurations[_c].interfaces); _k++)
            {
                _ifaces++;
                _eps += array_length(_d.configurations[_c].interfaces[_k].endpoints);
            }
    }
    check(_bad == "", "every UsbDeviceInfo (configurations, interfaces, endpoints) has the right fields" + (_bad == "" ? "" : ": " + _bad));
    log("  " + string(_ifaces) + " interface settings, " + string(_eps) + " endpoints");
    if (desktop)
    {
        if (array_length(devices) == 0) skip("this machine shows no USB device (fields not checked)");
        else
        {
            var _paths = {}, _dup = false;
            for (var _j = 0; _j < array_length(devices); _j++)
            {
                var _key = devices[_j].path + "@" + string(devices[_j].address);
                if (variable_struct_exists(_paths, _key)) _dup = true;
                _paths[$ _key] = true;
            }
            check(!_dup, "device paths are unique");
        }
    }

    // filters
    var _none = usb_enumerate(0x0001, 0x0001, false);
    check(is_array(_none) && array_length(_none) == 0, "usb_enumerate(0x0001, 0x0001) is empty");
    var _vid = 0, _pid = 0;
    for (var _m = 0; _m < array_length(devices) && _vid == 0; _m++) { _vid = devices[_m].vendor_id; _pid = devices[_m].product_id; }
    if (_vid != 0)
    {
        var _f = usb_enumerate(_vid, 0, false);
        var _all = is_array(_f) && array_length(_f) > 0;
        for (var _k2 = 0; _all && _k2 < array_length(_f); _k2++) if (_f[_k2].vendor_id != _vid) _all = false;
        check(_all, "usb_enumerate(vendor 0x" + usb_demo_hex(_vid, 4) + ", 0) only lists that vendor");
        var _g = usb_enumerate(_vid, _pid, false);
        var _all2 = is_array(_g) && array_length(_g) > 0;
        for (var _k3 = 0; _all2 && _k3 < array_length(_g); _k3++) if (_g[_k3].product_id != _pid) _all2 = false;
        check(_all2, "usb_enumerate(vendor, product) only lists that product");
    }

    // with strings: the same devices, has_access from a test open
    _t0 = get_timer();
    var _ws = usb_enumerate(0, 0, true);
    _ms = (get_timer() - _t0) / 1000;
    if (check(is_array(_ws), "usb_enumerate(0, 0, true) returns an array"))
    {
        check(abs(array_length(_ws) - array_length(devices)) <= 1, "with strings lists the same devices ("
            + string(array_length(_ws)) + " vs " + string(array_length(devices)) + ", " + string_format(_ms, 1, 1) + " ms)");
        var _named = 0, _access = 0, _bad2 = "";
        for (var _n = 0; _n < array_length(_ws); _n++)
        {
            if (_ws[_n].product != "" || _ws[_n].manufacturer != "") _named++;
            if (_ws[_n].has_access) _access++;
            var _why2 = check_info(_ws[_n]);
            if (_why2 != "" && _bad2 == "") _bad2 = _why2;
        }
        check(_bad2 == "", "with strings: every field right" + (_bad2 == "" ? "" : ": " + _bad2));
        log("  with strings: " + string(_named) + " named, " + string(_access) + " openable");
        devices = _ws;
    }
    return true;
});

// 3. error paths: opening
array_push(steps, function()
{
    expect(usb_open(70000, 1, "", on_bad), UsbError.InvalidArgument, "usb_open(vendor 70000)");
    expect(usb_open(-1, 1, "", on_bad), UsbError.InvalidArgument, "usb_open(vendor -1)");
    expect(usb_open(0x0001, 0x0001, "", on_bad), UsbError.NotFound, "usb_open(0x0001, 0x0001) (no such device)");
    expect(usb_open(0x0001, 0x0001, "SERIAL", on_bad), UsbError.NotFound, "usb_open(0x0001, 0x0001, serial)");
    expect(usb_open_path("", on_bad), UsbError.InvalidArgument, "usb_open_path(\"\")");
    var _r = usb_open_path("gmusb-no-such-device-path", on_bad);
    check(_r == UsbError.NotFound, "usb_open_path(no such path) -> " + usb_demo_error_name(_r));
    check(string_length(usb_last_error()) > 0, "... and sets usb_last_error");
    check(usb_get_open_count() == 0, "failed opens leave no handle");
    return true;
});

// 4. error paths: bad handles
array_push(steps, function()
{
    var _h = 987654;
    expect(usb_close(_h), UsbError.InvalidHandle, "usb_close(bad handle)");
    check(usb_is_open(_h) == false, "usb_is_open(bad handle) is false");
    check(is_undefined(usb_get_device_info(_h)), "usb_get_device_info(bad handle) is undefined");
    check(usb_get_string_descriptor(_h, 1) == "", "usb_get_string_descriptor(bad handle) is \"\"");
    expect(usb_get_configuration(_h), UsbError.InvalidHandle, "usb_get_configuration(bad handle)");
    expect(usb_set_configuration(_h, 1), UsbError.InvalidHandle, "usb_set_configuration(bad handle)");
    expect(usb_claim_interface(_h, 0), UsbError.InvalidHandle, "usb_claim_interface(bad handle)");
    expect(usb_release_interface(_h, 0), UsbError.InvalidHandle, "usb_release_interface(bad handle)");
    expect(usb_set_interface_alt_setting(_h, 0, 0), UsbError.InvalidHandle, "usb_set_interface_alt_setting(bad handle)");
    check(usb_kernel_driver_active(_h, 0) == false, "usb_kernel_driver_active(bad handle) is false");
    expect(usb_detach_kernel_driver(_h, 0), UsbError.InvalidHandle, "usb_detach_kernel_driver(bad handle)");
    expect(usb_attach_kernel_driver(_h, 0), UsbError.InvalidHandle, "usb_attach_kernel_driver(bad handle)");
    expect(usb_set_auto_detach_kernel_driver(_h, true), UsbError.InvalidHandle, "usb_set_auto_detach_kernel_driver(bad handle)");
    var _ctl = usb_control_transfer(_h, 0x80, 6, 0x100, 0, buf, 0, 18, 100);
    check(_ctl == UsbError.InvalidHandle || (web && _ctl == UsbError.Unsupported), "usb_control_transfer(bad handle) -> " + usb_demo_error_name(_ctl));
    var _blk = usb_bulk_transfer(_h, 0x81, buf, 0, 64, 100);
    check(_blk == UsbError.InvalidHandle || (web && _blk == UsbError.Unsupported), "usb_bulk_transfer(bad handle) -> " + usb_demo_error_name(_blk));
    var _int = usb_interrupt_transfer(_h, 0x81, buf, 0, 64, 100);
    check(_int == UsbError.InvalidHandle || (web && _int == UsbError.Unsupported), "usb_interrupt_transfer(bad handle) -> " + usb_demo_error_name(_int));
    expect(usb_get_last_transferred(_h), UsbError.InvalidHandle, "usb_get_last_transferred(bad handle)");
    expect(usb_cancel_transfer(123456), UsbError.InvalidHandle, "usb_cancel_transfer(unknown id)");
    expect(usb_clear_halt(_h, 0x81), UsbError.InvalidHandle, "usb_clear_halt(bad handle)");
    expect(usb_reset_device(_h), UsbError.InvalidHandle, "usb_reset_device(bad handle)");
    return true;
});

// 5. async calls with a bad handle: they fail at once AND call their callback exactly once
array_push(steps, function()
{
    if (step_frames == 0)
    {
        var _h = 987654;
        step_state.r1 = usb_control_transfer_async(_h, 0x80, 6, 0x100, 0, buf, 0, 18, 100, on_result("bad_ctl"));
        step_state.r2 = usb_bulk_transfer_async(_h, 0x81, buf, 0, 64, 100, on_result("bad_bulk"));
        step_state.r3 = usb_interrupt_transfer_async(_h, 0x81, buf, 0, 64, 100, on_result("bad_int"));
        expect(step_state.r1, UsbError.InvalidHandle, "usb_control_transfer_async(bad handle)");
        expect(step_state.r2, UsbError.InvalidHandle, "usb_bulk_transfer_async(bad handle)");
        expect(step_state.r3, UsbError.InvalidHandle, "usb_interrupt_transfer_async(bad handle)");
        return false;
    }
    if (step_frames < 10) return false;
    var _keys = ["bad_ctl", "bad_bulk", "bad_int"];
    var _types = [UsbTransferType.Control, UsbTransferType.Bulk, UsbTransferType.Interrupt];
    for (var _i = 0; _i < 3; _i++)
    {
        var _a = results_of(_keys[_i]);
        if (check(array_length(_a) == 1, _keys[_i] + ": the callback ran exactly once (" + string(array_length(_a)) + ")"))
        {
            var _r = _a[0];
            check(_r.transfer_id == 0 && _r.error == UsbError.InvalidHandle && _r.transfer_type == _types[_i] && _r.length == 0
                && _r.requested == (_i == 0 ? 18 : 64), _keys[_i] + ": transfer_id 0, InvalidHandle, its type and length");
        }
    }
    check(usb_get_pending_count() == 0, "nothing left running");
    return true;
});

// 6. hot-plug watcher: starts, reports nothing for devices already there, stops
array_push(steps, function()
{
    if (step_frames == 0)
    {
        expect(usb_watch(on_watch, 50), UsbError.InvalidArgument, "usb_watch(interval 50)");
        expect(usb_watch(on_watch, 20000), UsbError.InvalidArgument, "usb_watch(interval 20000)");
        expect(usb_watch(on_watch, 200), UsbError.Ok, "usb_watch(callback, 200)");
        expect(usb_watch(on_watch, 0), UsbError.Ok, "usb_watch again replaces the callback");
        return false;
    }
    if (step_frames < 75) return false;   // ~1.2 s: two or more polls
    // unplugs / plugs during the test would show up here; none is expected on a quiet machine
    var _n = array_length(cb.watch);
    if (_n == 0) check(true, "no DeviceAdded / DeviceRemoved for devices already there");
    else
    {
        var _ok = true;
        for (var _i = 0; _i < _n; _i++) if (!is_struct(cb.watch[_i].device) || (cb.watch[_i].type != UsbEventType.DeviceAdded && cb.watch[_i].type != UsbEventType.DeviceRemoved)) _ok = false;
        check(_ok, string(_n) + " hot-plug event(s) during the test (someone plugged something?), each with its device");
    }
    expect(usb_unwatch(), UsbError.Ok, "usb_unwatch");
    expect(usb_unwatch(), UsbError.Ok, "usb_unwatch twice");
    return true;
});

// 7. access request: always exactly one callback
array_push(steps, function()
{
    if (step_frames == 0)
    {
        step_state.r = usb_request_access(0x0001, 0x0001, -1, on_access);
        log("usb_request_access(0x0001, 0x0001) -> " + usb_demo_error_name(step_state.r));
        check(step_state.r == UsbError.Ok || step_state.r == UsbError.AccessDenied || step_state.r == UsbError.Unsupported
            || step_state.r == UsbError.NoActivity, "usb_request_access returns Ok or an error");
        return false;
    }
    if (array_length(cb.access) == 0 && step_frames < 120) return false;
    if (step_state[$ "checked"] ?? false) { if (step_frames < 140) return false; check(array_length(cb.access) == 1, "... and not a second time"); return true; }
    step_state.checked = true;
    if (check(array_length(cb.access) == 1, "usb_request_access: the callback ran exactly once (" + string(array_length(cb.access)) + ")"))
    {
        var _r = cb.access[0];
        check(is_boolish(_r.success) && is_numeric(_r.error) && is_string(_r.message) && is_array(_r.devices),
            "UsbAccessResult has success / error / message / devices");
        log("  access: success " + string(_r.success) + ", " + usb_demo_error_name(_r.error) + " \"" + _r.message + "\", "
            + string(array_length(_r.devices)) + " device(s)");
        if (desktop) check(_r.success == false && array_length(_r.devices) == 0, "desktop: nothing matches 0001:0001");
        if (web) check(_r.success == false, "HTML5 without a click: the browser refuses the chooser");
    }
    return false;   // a second callback would show up within the next frames
});

// 8. a device that opens: standard requests, sync and async, cancel, close
array_push(steps, function()
{
    if (step_frames == 0)
    {
        // find a device that opens (desktop: has_access from the strings pass; others: allowed devices)
        handle = -1;
        device = undefined;
        for (var _i = 0; _i < array_length(devices) && handle <= 0; _i++)
        {
            if (!devices[_i].has_access) continue;
            var _h = usb_open_path(devices[_i].path, on_event);
            if (_h > 0) { handle = _h; device = devices[_i]; }
            else log("  could not open " + usb_demo_device_label(devices[_i]) + ": " + usb_demo_error_name(_h) + " " + usb_last_error());
        }
        if (handle <= 0)
        {
            if (platform == "Linux")
                for (var _i = 0; _i < array_length(devices); _i++)
                {
                    // no udev rule: listed with its names, has_access false, opening says why
                    var _r = usb_open_path(devices[_i].path, on_event);
                    check(_r == UsbError.AccessDenied && string_pos("udev", usb_last_error()) > 0 && !usb_has_access(devices[_i].path),
                        "no rights on " + usb_demo_device_label(devices[_i]) + ": AccessDenied, names the udev rule");
                }
            skip("no device on this machine can be opened (Windows: none has WinUSB; HTML5: none allowed; run with ?usb_mock=1): hardware checks skipped");
            step_state.skip = true;
            return true;
        }
        log("opened " + usb_demo_device_label(device) + " at " + device.path + " as handle " + string(handle));
        check(usb_get_open_count() == 1, "usb_get_open_count is 1");
        return false;
    }
    // the Opened event (HTML5 opens asynchronously)
    var _opened = undefined;
    for (var _k = 0; _k < array_length(cb.events); _k++) if (cb.events[_k].type == UsbEventType.Opened && cb.events[_k].handle == handle) _opened = cb.events[_k];
    if (is_undefined(_opened) && step_frames < 120) return false;
    if (check(is_struct(_opened), "an Opened event arrived"))
        check(is_struct(_opened.device) && _opened.device.vendor_id == device.vendor_id && _opened.device.product_id == device.product_id,
            "Opened carries the device");
    check(usb_is_open(handle) == true, "usb_is_open is true");
    var _info = usb_get_device_info(handle);
    check(is_struct(_info) && _info.vendor_id == device.vendor_id && check_info(_info) == "", "usb_get_device_info has the device");
    var _cfg = usb_get_configuration(handle);
    check(is_numeric(_cfg) && _cfg >= 0, "usb_get_configuration -> " + string(_cfg));
    return true;
});

// 9. synchronous control requests (desktop / Android; HTML5 answers Unsupported)
array_push(steps, function()
{
    if (handle <= 0) { skip("sync control requests (no device)"); return true; }
    var _std_in = UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device;
    if (web)
    {
        expect(usb_control_transfer(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, buf, 0, 18, 500),
            UsbError.Unsupported, "HTML5: usb_control_transfer (sync)");
        return true;
    }
    buffer_fill(buf, 0, buffer_u8, 0, 64);
    var _n = usb_control_transfer(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, buf, 0, 18, 1000);
    if (check(_n == 18, "GET_DESCRIPTOR device (sync) -> " + string(_n) + " bytes"))
    {
        log("  " + usb_demo_buffer_hex(buf, 0, 18));
        check(buffer_peek(buf, 0, buffer_u8) == 18 && buffer_peek(buf, 1, buffer_u8) == UsbDescriptorType.Device, "bLength 18, bDescriptorType 1");
        check(buffer_peek(buf, 8, buffer_u16) == device.vendor_id && buffer_peek(buf, 10, buffer_u16) == device.product_id, "idVendor / idProduct match the list");
        check(usb_get_last_transferred(handle) == 18, "usb_get_last_transferred is 18");
        step_state.iproduct = buffer_peek(buf, 15, buffer_u8);
    }
    // offset: the answer lands at offset 100
    buffer_fill(buf, 0, buffer_u8, 0xEE, 200);
    var _m = usb_control_transfer(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, buf, 100, 18, 1000);
    check(_m == 18 && buffer_peek(buf, 99, buffer_u8) == 0xEE && buffer_peek(buf, 100, buffer_u8) == 18 && buffer_peek(buf, 118, buffer_u8) == 0xEE,
        "the answer lands at offset 100 and nowhere else");
    // a short read: wLength 8 gives the first 8 bytes
    var _s = usb_control_transfer(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, buf, 0, 8, 1000);
    check(_s == 8, "GET_DESCRIPTOR device with wLength 8 -> " + string(_s));
    // configuration descriptor header, then the whole thing
    var _c = usb_control_transfer(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Configuration << 8, 0, buf, 0, 9, 1000);
    if (check(_c == 9 && buffer_peek(buf, 1, buffer_u8) == UsbDescriptorType.Configuration, "GET_DESCRIPTOR configuration header -> " + string(_c)))
    {
        var _total = buffer_peek(buf, 2, buffer_u16);
        var _all = usb_control_transfer(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Configuration << 8, 0, buf, 0, min(_total, 4096), 1000);
        check(_all == min(_total, 4096), "GET_DESCRIPTOR configuration, all " + string(_total) + " bytes -> " + string(_all));
    }
    // GET_STATUS (2 bytes)
    var _st = usb_control_transfer(handle, _std_in, UsbRequest.GetStatus, 0, 0, buf, 0, 2, 1000);
    check(_st == 2, "GET_STATUS device -> " + string(_st));
    // languages and a string
    var _l = usb_control_transfer(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.StringDescriptor << 8, 0, buf, 0, 255, 1000);
    if (_l >= 4)
    {
        check(buffer_peek(buf, 1, buffer_u8) == UsbDescriptorType.StringDescriptor, "string descriptor 0 lists languages (first 0x" + usb_demo_hex(buffer_peek(buf, 2, buffer_u16), 4) + ")");
        var _ip = step_state[$ "iproduct"] ?? 0;
        if (_ip > 0)
        {
            var _p = usb_get_string_descriptor(handle, _ip);
            log("  product string " + string(_ip) + ": \"" + _p + "\"");
            check(is_string(_p) && _p != "", "usb_get_string_descriptor(iProduct) is a non-empty string");
            if (device.product != "") check(_p == device.product, "... and matches the list's product");
        }
        else skip("the device has no product string");
    }
    else if (_l == 0 || _l == UsbError.Stall) skip("the device has no string descriptors (" + usb_demo_error_name(_l) + ")");
    else check(false, "string descriptor 0 -> " + usb_demo_error_name(_l));
    check(usb_get_string_descriptor(handle, 0) == "", "usb_get_string_descriptor(index 0) is \"\"");
    // bad arguments on a good handle
    expect(usb_control_transfer(handle, _std_in, 6, 0x100, 0, small, 4, 18, 100), UsbError.InvalidArgument, "control transfer past the buffer's end");
    expect(usb_control_transfer(handle, _std_in, 6, 0x100, 0, buf, -1, 18, 100), UsbError.InvalidArgument, "control transfer at offset -1");
    expect(usb_control_transfer(handle, 300, 6, 0x100, 0, buf, 0, 18, 100), UsbError.InvalidArgument, "control transfer with request_type 300");
    expect(usb_control_transfer(handle, _std_in, 6, 70000, 0, buf, 0, 18, 100), UsbError.InvalidArgument, "control transfer with value 70000");
    expect(usb_bulk_transfer(handle, 0x80, buf, 0, 64, 100), UsbError.InvalidArgument, "bulk transfer on endpoint 0x80");
    expect(usb_bulk_transfer(handle, 0x81, small, 0, 64, 100), UsbError.InvalidArgument, "bulk transfer past the buffer's end");
    expect(usb_release_interface(handle, 7), UsbError.NotFound, "usb_release_interface of an interface not claimed");
    return true;
});

// 10. asynchronous control requests: each callback exactly once, the bytes in the buffer
array_push(steps, function()
{
    if (handle <= 0) { skip("async control requests (no device)"); return true; }
    var _std_in = UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device;
    if (step_frames == 0)
    {
        buffer_fill(buf2, 0, buffer_u8, 0xEE, 512);
        step_state.t1 = usb_control_transfer_async(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, buf2, 0, 18, 2000, on_result("a_dev"));
        step_state.t2 = usb_control_transfer_async(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Configuration << 8, 0, buf2, 64, 9, 2000, on_result("a_cfg"));
        step_state.t3 = usb_control_transfer_async(handle, _std_in, UsbRequest.GetStatus, 0, 0, buf2, 128, 2, 2000, on_result("a_status"));
        step_state.t4 = usb_control_transfer_async(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, small, 4, 18, 2000, on_result("a_bad"));
        check(step_state.t1 > 0 && step_state.t2 > 0 && step_state.t3 > 0, "three async control transfers start (ids " + string(step_state.t1) + ", " + string(step_state.t2) + ", " + string(step_state.t3) + ")");
        check(step_state.t1 != step_state.t2 && step_state.t2 != step_state.t3, "transfer ids are unique");
        expect(step_state.t4, UsbError.InvalidArgument, "an async transfer past the buffer's end");
        log("  pending: " + string(usb_get_pending_count()));
        return false;
    }
    var _all = array_length(results_of("a_dev")) > 0 && array_length(results_of("a_cfg")) > 0 && array_length(results_of("a_status")) > 0;
    if (!_all && step_frames < 240) return false;
    if (step_frames < 20) return false;   // and wait a little longer for a double call
    var _a = results_of("a_dev");
    if (check(array_length(_a) == 1, "GET_DESCRIPTOR device (async): callback once (" + string(array_length(_a)) + ")"))
    {
        var _r = _a[0];
        check(_r.error == UsbError.Ok && _r.length == 18 && _r.transfer_id == step_state.t1 && _r.handle == handle
            && _r.transfer_type == UsbTransferType.Control && _r.endpoint == 0 && _r.offset == 0 && _r.requested == 18,
            "result: Ok, 18 bytes, its id / handle / type / offset (" + usb_demo_error_name(_r.error) + ", " + string(_r.length) + ")");
        check(buffer_peek(buf2, 0, buffer_u8) == 18 && buffer_peek(buf2, 8, buffer_u16) == device.vendor_id
            && buffer_peek(buf2, 18, buffer_u8) == 0xEE, "the descriptor is in the buffer, nothing after it");
    }
    var _b = results_of("a_cfg");
    if (check(array_length(_b) == 1, "GET_DESCRIPTOR configuration (async): callback once"))
        check(_b[0].error == UsbError.Ok && _b[0].length == 9 && buffer_peek(buf2, 65, buffer_u8) == UsbDescriptorType.Configuration
            && buffer_peek(buf2, 63, buffer_u8) == 0xEE, "9 bytes at offset 64");
    var _c = results_of("a_status");
    if (check(array_length(_c) == 1, "GET_STATUS (async): callback once"))
        check(_c[0].error == UsbError.Ok && _c[0].length == 2, "2 bytes");
    var _d = results_of("a_bad");
    if (check(array_length(_d) == 1, "the bad async transfer: callback once"))
        check(_d[0].error == UsbError.InvalidArgument && _d[0].transfer_id == 0, "... with InvalidArgument and transfer_id 0");
    check(usb_get_pending_count() == 0, "usb_get_pending_count is back to 0");
    return true;
});

// 10b. claim an interface; when the OS lets us, read its IN endpoint (sync with a timeout, async, async cancelled)
array_push(steps, function()
{
    if (handle <= 0) { skip("claim / endpoint transfers (no device)"); return true; }
    if (step_frames == 0)
    {
        // the first interface of the active configuration, with an IN endpoint if it has one
        step_state.itf = -1; step_state.ep = -1; step_state.eptype = -1; step_state.mps = 64;
        var _cfgs = device.configurations;
        for (var _c = 0; _c < array_length(_cfgs) && step_state.itf < 0; _c++)
        {
            var _list = _cfgs[_c].interfaces;
            for (var _i = 0; _i < array_length(_list) && step_state.itf < 0; _i++)
            {
                var _itf = _list[_i];
                if (_itf.alternate_setting != 0) continue;
                // Linux would detach the kernel driver: leave keyboards / mice / disks / hubs to the system there
                if (platform == "Linux" && (_itf.class_code == 3 || _itf.class_code == 8 || _itf.class_code == 9)) continue;
                step_state.itf = _itf.number;
                for (var _e = 0; _e < array_length(_itf.endpoints); _e++)
                {
                    var _ep = _itf.endpoints[_e];
                    if (_ep.is_in && (_ep.transfer_type == UsbTransferType.Interrupt || _ep.transfer_type == UsbTransferType.Bulk))
                    { step_state.ep = _ep.address; step_state.eptype = _ep.transfer_type; step_state.mps = _ep.max_packet_size; break; }
                }
            }
        }
        if (step_state.itf < 0) { skip("no interface to claim"); return true; }
        var _r = usb_claim_interface(handle, step_state.itf);
        log("usb_claim_interface(" + string(step_state.itf) + ") -> " + usb_demo_error_name(_r) + (_r == UsbError.Ok ? "" : " " + usb_last_error()));
        check(_r == UsbError.Ok || _r == UsbError.AccessDenied || _r == UsbError.Busy || _r == UsbError.NoDriver || _r == UsbError.NotReady,
            "usb_claim_interface answers Ok or why not (" + usb_demo_error_name(_r) + ")");
        if (_r != UsbError.Ok)
        {
            skip("the OS keeps interface " + string(step_state.itf) + " for its own driver: endpoint transfers not tried");
            return true;
        }
        step_state.claimed = true;
        expect(usb_set_interface_alt_setting(handle, step_state.itf, 0), UsbError.Ok, "usb_set_interface_alt_setting(alt 0)");
        if (step_state.ep < 0) { skip("interface " + string(step_state.itf) + " has no IN endpoint"); expect(usb_release_interface(handle, step_state.itf), UsbError.Ok, "usb_release_interface"); return true; }
        var _len = max(8, step_state.mps);
        var _t0 = get_timer();
        var _n = (step_state.eptype == UsbTransferType.Interrupt) ? usb_interrupt_transfer(handle, step_state.ep, buf, 0, _len, 50)
                                                                 : usb_bulk_transfer(handle, step_state.ep, buf, 0, _len, 50);
        var _ms = (get_timer() - _t0) / 1000;
        if (web) expect(_n, UsbError.Unsupported, "HTML5: synchronous endpoint transfer");
        else check(_n >= 0 || _n == UsbError.Timeout, usb_demo_type_name(step_state.eptype) + " IN 0x" + usb_demo_hex(step_state.ep)
            + " (sync, 50 ms) -> " + (_n >= 0 ? string(_n) + " bytes" : usb_demo_error_name(_n)) + " in " + string_format(_ms, 1, 1) + " ms");
        if (_n == UsbError.Timeout) check(_ms >= 40 && _ms < 1000, "... the timeout took about 50 ms");
        // async with a timeout, and one with no timeout that we cancel
        step_state.a = (step_state.eptype == UsbTransferType.Interrupt)
            ? usb_interrupt_transfer_async(handle, step_state.ep, buf2, 0, _len, 100, on_result("ep_timeout"))
            : usb_bulk_transfer_async(handle, step_state.ep, buf2, 0, _len, 100, on_result("ep_timeout"));
        step_state.b = (step_state.eptype == UsbTransferType.Interrupt)
            ? usb_interrupt_transfer_async(handle, step_state.ep, buf2, 1024, _len, 0, on_result("ep_cancel"))
            : usb_bulk_transfer_async(handle, step_state.ep, buf2, 1024, _len, 0, on_result("ep_cancel"));
        check(step_state.a > 0 && step_state.b > 0, "two async IN transfers start");
        return false;
    }
    if (step_frames == 30) expect(usb_cancel_transfer(step_state.b), UsbError.Ok, "usb_cancel_transfer of the waiting one");
    if (step_frames < 60) return false;
    var _a = results_of("ep_timeout");
    if (check(array_length(_a) == 1, "the 100 ms async transfer: callback once"))
        check(_a[0].error == UsbError.Ok || _a[0].error == UsbError.Timeout, "... ended " + usb_demo_error_name(_a[0].error) + " with " + string(_a[0].length) + " bytes");
    var _b = results_of("ep_cancel");
    if (check(array_length(_b) == 1, "the cancelled async transfer: callback once"))
        check(_b[0].error == UsbError.Cancelled || _b[0].error == UsbError.Ok, "... ended " + usb_demo_error_name(_b[0].error));
    check(usb_get_pending_count() == 0, "nothing left running");
    expect(usb_release_interface(handle, step_state.itf), UsbError.Ok, "usb_release_interface");
    return true;
});

// 10c. GMUSB's test device (1209:0001 "Mock loopback": tools/linux/virtual_usb.py, or ?usb_mock=1 in a browser):
// what goes into bulk OUT 0x01 comes back from bulk IN 0x81, also with several transfers running at once
array_push(steps, function()
{
    if (!is_test_device()) { skip("bulk loopback (only with GMUSB's test device)"); return true; }
    if (step_frames == 0)
    {
        expect(usb_claim_interface(handle, 0), UsbError.Ok, "loopback: usb_claim_interface(0)");
        for (var _i = 0; _i < 2048; _i++) buffer_poke(buf, _i, buffer_u8, (_i * 7 + 13) & 0xFF);
        buffer_fill(buf2, 0, buffer_u8, 0xEE, 4096);
        // 8 reads wait, then 8 writes of different sizes: each read gets the bytes of one write
        step_state.ok = true;
        for (var _i = 0; _i < 8; _i++)
            if (usb_bulk_transfer_async(handle, 0x81, buf2, _i * 512, 512, 3000, on_result("in" + string(_i))) <= 0) step_state.ok = false;
        for (var _i = 0; _i < 8; _i++)
            if (usb_bulk_transfer_async(handle, 0x01, buf, _i * 100, 10 + _i, 3000, on_result("out" + string(_i))) <= 0) step_state.ok = false;
        check(step_state.ok, "8 reads and 8 writes start");
        return false;
    }
    if (usb_get_pending_count() > 0 && step_frames < 240) return false;
    if (step_frames < 20) return false;
    var _once = true, _sizes = true, _bytes = true;
    for (var _i = 0; _i < 8; _i++)
    {
        var _in = results_of("in" + string(_i)), _out = results_of("out" + string(_i));
        if (array_length(_in) != 1 || array_length(_out) != 1) { _once = false; continue; }
        if (_in[0].error != UsbError.Ok || _out[0].error != UsbError.Ok || _in[0].length != 10 + _i || _out[0].length != 10 + _i) _sizes = false;
        for (var _b = 0; _b < 10 + _i; _b++)
            if (buffer_peek(buf2, _i * 512 + _b, buffer_u8) != buffer_peek(buf, _i * 100 + _b, buffer_u8)) _bytes = false;
        if (buffer_peek(buf2, _i * 512 + 10 + _i, buffer_u8) != 0xEE) _bytes = false;
    }
    check(_once, "16 async transfers: each callback once");
    check(_sizes, "... all Ok with their lengths (short reads included)");
    check(_bytes, "... and every byte came back in order, nothing past the end");
    expect(usb_release_interface(handle, 0), UsbError.Ok, "usb_release_interface(0)");
    return true;
});

// 10d. the rest of the virtual Linux device: synchronous loopback, stalls, overflow, alternate settings, names with
// any character, two handles on one device, kernel drivers, reset (see virtual_usb.py for its vendor requests)
array_push(steps, function()
{
    if (!is_test_device() || platform != "Linux") { skip("virtual Linux device checks (tools/linux/run_virtual.sh)"); return true; }
    var _vout = UsbDirection.Out | UsbRequestKind.Vendor | UsbRecipient.Device;
    var _vin = UsbDirection.In | UsbRequestKind.Vendor | UsbRecipient.Device;
    if (step_frames == 0)
    {
        check(device.manufacturer == "GMUSB" && device.serial_number == "VIRT0001", "the list has its maker and serial");
        check(usb_has_access(device.path) && !usb_has_access("99-99"), "usb_has_access: true for it, false for a path that is not there");
        check(usb_get_string_descriptor(handle, 4) == "Ñandú 日本 🎮", "a string descriptor with any character: \"" + usb_get_string_descriptor(handle, 4) + "\"");
        check(usb_get_string_descriptor(handle, 99) == "" && usb_last_error() != "", "a string it does not have is \"\" with an error");
        expect(usb_claim_interface(handle, 9), UsbError.NotFound, "claiming an interface it does not have");
        expect(usb_bulk_transfer(handle, 0x01, buf, 0, 8, 200), UsbError.NotFound, "a bulk transfer before claiming its interface");
        expect(usb_claim_interface(handle, 0), UsbError.Ok, "usb_claim_interface(0)");
        // bulk, sync
        check(usb_bulk_transfer(handle, 0x01, buf, 0, 2000, 1000) == 2000, "bulk OUT 2000 bytes (sync)");
        buffer_fill(buf2, 0, buffer_u8, 0xEE, 4096);
        check(usb_bulk_transfer(handle, 0x81, buf2, 5, 4000, 1000) == 2000, "bulk IN 4000 asked, 2000 there (sync)");
        check(usb_get_last_transferred(handle) == 2000, "usb_get_last_transferred is 2000");
        var _same = (buffer_peek(buf2, 4, buffer_u8) == 0xEE && buffer_peek(buf2, 2005, buffer_u8) == 0xEE);
        for (var _i = 0; _i < 2000; _i++) if (buffer_peek(buf2, 5 + _i, buffer_u8) != buffer_peek(buf, _i, buffer_u8)) _same = false;
        check(_same, "... the same bytes at offset 5, nothing around them");
        expect(usb_bulk_transfer(handle, 0x81, buf2, 0, 64, 60), UsbError.Timeout, "bulk IN with nothing to read");
        expect(usb_bulk_transfer(handle, 0x8F, buf2, 0, 64, 60), UsbError.NotFound, "an endpoint it does not have");
        // vendor control requests with data both ways
        check(usb_control_transfer(handle, _vout, 1, 0, 0, buf, 100, 600, 1000) == 600, "vendor OUT request, 600 bytes");
        buffer_fill(buf2, 0, buffer_u8, 0xEE, 700);
        check(usb_control_transfer(handle, _vin, 1, 0, 0, buf2, 0, 700, 1000) == 600, "vendor IN request gives the 600 back");
        _same = (buffer_peek(buf2, 600, buffer_u8) == 0xEE);
        for (var _i = 0; _i < 600; _i++) if (buffer_peek(buf2, _i, buffer_u8) != buffer_peek(buf, 100 + _i, buffer_u8)) _same = false;
        check(_same, "... the same bytes");
        // errors the device gives
        expect(usb_control_transfer(handle, _vin, 2, 0, 0, buf2, 0, 8, 1000), UsbError.Stall, "a request the device refuses");
        expect(usb_control_transfer(handle, _vout, 4, 0, 0, buf, 0, 0, 1000), 0, "halt endpoint 0x81");
        expect(usb_bulk_transfer(handle, 0x81, buf2, 0, 64, 500), UsbError.Stall, "bulk IN on a halted endpoint");
        expect(usb_clear_halt(handle, 0x81), UsbError.Ok, "usb_clear_halt(0x81)");
        check(usb_bulk_transfer(handle, 0x01, buf, 0, 7, 500) == 7 && usb_bulk_transfer(handle, 0x81, buf2, 0, 64, 500) == 7, "... and it works again");
        usb_control_transfer(handle, _vout, 6, 0, 0, buf, 0, 0, 1000);
        expect(usb_bulk_transfer(handle, 0x81, buf2, 0, 64, 500), UsbError.Overflow, "the device sends too much");
        // alternate setting 1 adds an interrupt endpoint
        expect(usb_interrupt_transfer(handle, 0x83, buf2, 0, 8, 200), UsbError.NotFound, "interrupt endpoint before its alternate setting");
        expect(usb_set_interface_alt_setting(handle, 0, 5), UsbError.NotFound, "an alternate setting it does not have");
        expect(usb_set_interface_alt_setting(handle, 0, 1), UsbError.Ok, "usb_set_interface_alt_setting(0, 1)");
        var _n1 = usb_interrupt_transfer(handle, 0x83, buf2, 0, 8, 500), _c1 = buffer_peek(buf2, 0, buffer_u32);
        var _n2 = usb_interrupt_transfer(handle, 0x83, buf2, 0, 8, 500), _c2 = buffer_peek(buf2, 0, buffer_u32);
        check(_n1 == 8 && _n2 == 8 && _c2 == _c1 + 1, "interrupt IN, two reports in order (" + string(_c1) + ", " + string(_c2) + ")");
        // a second handle on the same device
        var _h2 = usb_open_path(device.path, on_event);
        check(_h2 > 0 && _h2 != handle, "the device opens a second time");
        expect(usb_claim_interface(_h2, 0), UsbError.Busy, "its interface is busy for the second handle");
        expect(usb_set_configuration(_h2, 1), UsbError.Busy, "usb_set_configuration while an interface is in use");
        expect(usb_close(_h2), UsbError.Ok, "closing the second handle");
        check(usb_interrupt_transfer(handle, 0x83, buf2, 0, 8, 500) == 8, "the first one still works");
        expect(usb_release_interface(handle, 0), UsbError.Ok, "usb_release_interface(0)");
        expect(usb_bulk_transfer(handle, 0x01, buf, 0, 8, 200), UsbError.NotFound, "a bulk transfer after releasing it");
        // interface 1 is a HID interface the system drives
        check(!usb_kernel_driver_active(handle, 0) && usb_kernel_driver_active(handle, 1), "a system driver has interface 1, none has 0");
        expect(usb_set_auto_detach_kernel_driver(handle, false), UsbError.Ok, "auto detach off");
        expect(usb_claim_interface(handle, 1), UsbError.Busy, "claiming the driver's interface");
        expect(usb_detach_kernel_driver(handle, 1), UsbError.Ok, "usb_detach_kernel_driver");
        check(!usb_kernel_driver_active(handle, 1), "... it let go");
        expect(usb_detach_kernel_driver(handle, 1), UsbError.NotFound, "detaching again: there is none");
        expect(usb_attach_kernel_driver(handle, 1), UsbError.Ok, "usb_attach_kernel_driver");
        check(usb_kernel_driver_active(handle, 1), "... it is back");
        expect(usb_set_auto_detach_kernel_driver(handle, true), UsbError.Ok, "auto detach on");
        expect(usb_claim_interface(handle, 1), UsbError.Ok, "claiming it takes it from the driver");
        expect(usb_release_interface(handle, 1), UsbError.Ok, "releasing it");
        check(usb_kernel_driver_active(handle, 1), "... gives it back to the driver");
        // access requests by class
        cb.access = [];
        usb_request_access(0, 0, 0xFF, on_access);
        usb_request_access(0x1209, 1, 8, on_access);
        step_state.a = usb_control_transfer_async(handle, _vin, 2, 0, 0, buf2, 0, 8, 1000, on_result("stall"));
        return false;
    }
    if (step_frames < 15) return false;
    if (check(array_length(cb.access) == 2, "two access requests, two answers"))
    {
        check(cb.access[0].success && array_length(cb.access[0].devices) == 1, "by class 0xFF: the test device, allowed");
        check(!cb.access[1].success && cb.access[1].error == UsbError.NotFound, "by class 8 (storage): nothing");
    }
    var _s = results_of("stall");
    check(array_length(_s) == 1 && _s[0].error == UsbError.Stall, "a refused async request ends Stall");
    expect(usb_reset_device(handle), UsbError.Ok, "usb_reset_device");
    check(usb_get_configuration(handle) == 1 && usb_is_open(handle), "the handle still works after the reset");
    return true;
});

// 11. cancel: an async request cancelled at once ends Ok (it was quicker) or Cancelled, exactly once
array_push(steps, function()
{
    if (handle <= 0) { skip("cancel (no device)"); return true; }
    if (step_frames == 0)
    {
        var _std_in = UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device;
        step_state.id = usb_control_transfer_async(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Configuration << 8, 0, buf2, 0, 255, 2000, on_result("cancel"));
        var _c = usb_cancel_transfer(step_state.id);
        check(step_state.id > 0 && (_c == UsbError.Ok || _c == UsbError.InvalidHandle),
            "usb_cancel_transfer right after the start -> " + usb_demo_error_name(_c));
        return false;
    }
    var _a = results_of("cancel");
    if (array_length(_a) == 0 && step_frames < 240) return false;
    if (step_frames < 20) return false;
    if (check(array_length(_a) == 1, "the cancelled transfer: callback once (" + string(array_length(_a)) + ")"))
        check(_a[0].error == UsbError.Ok || _a[0].error == UsbError.Cancelled, "... ended " + usb_demo_error_name(_a[0].error));
    expect(usb_cancel_transfer(step_state.id), UsbError.InvalidHandle, "cancelling it again");
    return true;
});

// 12. close: transfers still running get Cancelled, the handle is gone
array_push(steps, function()
{
    if (handle <= 0) { skip("close (no device)"); return true; }
    if (step_frames == 0)
    {
        var _std_in = UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device;
        step_state.id = usb_control_transfer_async(handle, _std_in, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, buf2, 256, 18, 2000, on_result("closing"));
        expect(usb_close(handle), UsbError.Ok, "usb_close");
        check(usb_get_open_count() == 0, "usb_get_open_count is 0");
        check(usb_is_open(handle) == false, "usb_is_open is false after close");
        expect(usb_close(handle), UsbError.InvalidHandle, "usb_close twice");
        var _r = usb_control_transfer_async(handle, _std_in, 6, 0x100, 0, buf2, 0, 18, 100, on_result("after_close"));
        expect(_r, UsbError.InvalidHandle, "an async transfer on the closed handle");
        return false;
    }
    if (step_frames < 30) return false;
    var _a = results_of("closing");
    if (check(array_length(_a) == 1, "the transfer running at close: callback once (" + string(array_length(_a)) + ")"))
        check(_a[0].error == UsbError.Ok || _a[0].error == UsbError.Cancelled, "... ended " + usb_demo_error_name(_a[0].error));
    check(array_length(results_of("after_close")) == 1, "the refused one: callback once");
    check(usb_get_pending_count() == 0, "nothing left running");
    handle = -1;
    return true;
});

// 12b. the virtual Linux device is pulled out while a read waits, and comes back
array_push(steps, function()
{
    if (!is_test_device() || platform != "Linux") { skip("unplugging while open (tools/linux/run_virtual.sh)"); return true; }
    if (step_frames == 0)
    {
        cb.watch = []; cb.events = [];
        expect(usb_watch(on_watch, 100), UsbError.Ok, "usb_watch");
        step_state.h = usb_open_path(device.path, on_event);
        expect(usb_claim_interface(step_state.h, 0), UsbError.Ok, "open and claim again");
        usb_bulk_transfer_async(step_state.h, 0x81, buf2, 0, 64, 0, on_result("pulled"));
        usb_control_transfer(step_state.h, UsbRequestKind.Vendor, 3, 0, 0, buf, 0, 0, 1000);   // "unplug yourself"
        return false;
    }
    var _back = undefined, _gone = undefined;
    for (var _i = 0; _i < array_length(cb.watch); _i++)
    {
        var _w = cb.watch[_i];
        if (!is_struct(_w.device) || _w.device.vendor_id != 0x1209) continue;
        if (_w.type == UsbEventType.DeviceRemoved) _gone = _w; else if (!is_undefined(_gone)) _back = _w;
    }
    if (is_undefined(_back) && step_frames < 400) return false;
    if (!(step_state[$ "late"] ?? false)) { step_state.late = true; step_state.f = step_frames; }
    if (step_frames < step_state.f + 20) return false;
    var _p = results_of("pulled");
    check(array_length(_p) == 1 && _p[0].error == UsbError.Disconnected, "the waiting read ends Disconnected, once ("
        + (array_length(_p) > 0 ? usb_demo_error_name(_p[0].error) : "none") + ")");
    var _closed = 0;
    for (var _i = 0; _i < array_length(cb.events); _i++) if (cb.events[_i].type == UsbEventType.Closed && cb.events[_i].error == UsbError.Disconnected) _closed++;
    check(_closed == 1, "one Closed event with Disconnected (" + string(_closed) + ")");
    check(is_struct(_gone) && _gone.device.product == "Mock loopback", "DeviceRemoved names the device");
    check(is_struct(_back) && _back.device.product == "Mock loopback" && _back.device.has_access, "DeviceAdded when it is back, named and allowed");
    check(!usb_is_open(step_state.h), "usb_is_open is false");
    expect(usb_bulk_transfer(step_state.h, 0x01, buf, 0, 4, 100), UsbError.Disconnected, "a transfer on the old handle");
    expect(usb_claim_interface(step_state.h, 0), UsbError.Disconnected, "a claim on the old handle");
    expect(usb_close(step_state.h), UsbError.Ok, "closing the old handle");
    if (is_struct(_back))
    {
        var _h = usb_open(0x1209, 1, "VIRT0001", on_event);
        check(_h > 0, "it opens again, by its serial number");
        usb_close(_h);
    }
    usb_unwatch();
    return true;
});

// 13. shutdown and start again
array_push(steps, function()
{
    usb_shutdown();
    check(usb_get_open_count() == 0, "usb_shutdown: no handle open");
    check(is_string(usb_get_version()), "usb_get_version after shutdown");
    var _again = usb_enumerate(0, 0, false);
    check(is_array(_again) && (desktop ? abs(array_length(_again) - array_length(devices)) <= 1 : true),
        "usb_enumerate works again after usb_shutdown (" + string(is_array(_again) ? array_length(_again) : -1) + " devices)");
    usb_shutdown();
    check(true, "usb_shutdown twice is harmless");
    return true;
});
