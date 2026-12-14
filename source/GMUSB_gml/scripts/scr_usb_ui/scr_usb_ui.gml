// GMUSB demo: a small immediate-mode UI (Draw GUI only) and the demo's shared helpers / state.

#macro USB_COL_BG       make_colour_rgb(22, 24, 30)
#macro USB_COL_PANEL    make_colour_rgb(34, 38, 48)
#macro USB_COL_ROW      make_colour_rgb(40, 45, 58)
#macro USB_COL_BTN      make_colour_rgb(52, 58, 74)
#macro USB_COL_BTN_HOT  make_colour_rgb(72, 82, 104)
#macro USB_COL_BTN_ON   make_colour_rgb(46, 120, 100)
#macro USB_COL_ACCENT   make_colour_rgb(90, 170, 230)
#macro USB_COL_TEXT     make_colour_rgb(230, 232, 238)
#macro USB_COL_DIM      make_colour_rgb(140, 146, 160)
#macro USB_COL_OK       make_colour_rgb(110, 220, 120)
#macro USB_COL_WARN     make_colour_rgb(250, 200, 90)
#macro USB_COL_BAD      make_colour_rgb(255, 100, 90)

// The Autotest configuration (Igor --config=Autotest) runs the checks at start-up
#macro GMUSB_AUTOTEST false
#macro Autotest:GMUSB_AUTOTEST true

/// Sizes the GUI layer to the window so the short side is at most 720 units. Call once per step.
function usb_demo_fit_gui()
{
    var _w = window_get_width(), _h = window_get_height();
    if (os_browser != browser_not_a_browser) { _w = browser_width; _h = browser_height; }
    if (_w <= 0 || _h <= 0) return;
    var _k = max(1, min(_w, _h) / 720);
    var _gw = round(_w / _k), _gh = round(_h / _k);
    if (display_get_gui_width() != _gw || display_get_gui_height() != _gh) display_set_gui_size(_gw, _gh);
    if (os_browser != browser_not_a_browser && (window_get_width() != _w || window_get_height() != _h))
    {
        window_set_size(_w, _h);
        surface_resize(application_surface, _w, _h);
    }
}

function usb_demo_mx() { return device_mouse_x_to_gui(0); }
function usb_demo_my() { return device_mouse_y_to_gui(0); }

/// A button; returns true on the frame it is released over it
function usb_demo_button(_x, _y, _w, _h, _label, _on = false, _enabled = true)
{
    var _hot = _enabled && point_in_rectangle(usb_demo_mx(), usb_demo_my(), _x, _y, _x + _w, _y + _h);
    var _col = _on ? USB_COL_BTN_ON : (_hot && device_mouse_check_button(0, mb_left) ? USB_COL_BTN_HOT : USB_COL_BTN);
    draw_set_alpha(_enabled ? 1 : 0.4);
    draw_set_colour(_col);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 10, 10, false);
    draw_set_colour(USB_COL_TEXT);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    draw_text(_x + _w / 2, _y + _h / 2, _label);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    draw_set_alpha(1);
    return _hot && device_mouse_check_button_released(0, mb_left);
}

/// The top bar: title on the left, a Back button on the right. Returns true when Back is used.
function usb_demo_header(_title, _back = true)
{
    var _gw = display_get_gui_width();
    draw_set_colour(USB_COL_PANEL);
    draw_rectangle(0, 0, _gw, 56, false);
    draw_set_colour(USB_COL_ACCENT);
    draw_set_valign(fa_middle);
    draw_text_transformed(20, 28, _title, 1.4, 1.4, 0);
    draw_set_valign(fa_top);
    if (!_back) return false;
    var _pressed = usb_demo_button(_gw - 130, 8, 120, 40, "Back");
    return _pressed || keyboard_check_released(vk_escape);
}

/// The footer line (last message)
function usb_demo_footer()
{
    draw_set_colour(USB_COL_DIM);
    draw_text(20, display_get_gui_height() - 30, global.usb_message);
}

function usb_demo_platform()
{
    if (os_browser != browser_not_a_browser) return "HTML5";
    switch (os_type)
    {
        case os_android: return "Android";
        case os_ios: return "iOS";
        case os_windows: return "Windows";
        case os_macosx: return "macOS";
        case os_linux: return "Linux";
    }
    return "other";
}

function usb_demo_error_name(_e)
{
    switch (_e)
    {
        case UsbError.Ok: return "Ok";
        case UsbError.InvalidHandle: return "InvalidHandle";
        case UsbError.InvalidArgument: return "InvalidArgument";
        case UsbError.NotFound: return "NotFound";
        case UsbError.AccessDenied: return "AccessDenied";
        case UsbError.OpenFailed: return "OpenFailed";
        case UsbError.IoFailed: return "IoFailed";
        case UsbError.Disconnected: return "Disconnected";
        case UsbError.Unsupported: return "Unsupported";
        case UsbError.Busy: return "Busy";
        case UsbError.Timeout: return "Timeout";
        case UsbError.Stall: return "Stall";
        case UsbError.Overflow: return "Overflow";
        case UsbError.Cancelled: return "Cancelled";
        case UsbError.NotReady: return "NotReady";
        case UsbError.NoDriver: return "NoDriver";
        case UsbError.NoActivity: return "NoActivity";
    }
    return (_e >= 0) ? string(_e) : "error " + string(_e);
}

/// A USB class code as a word
function usb_demo_class_name(_c)
{
    switch (_c)
    {
        case 0x00: return "per interface";
        case 0x01: return "audio";
        case 0x02: return "CDC control";
        case 0x03: return "HID";
        case 0x05: return "physical";
        case 0x06: return "image";
        case 0x07: return "printer";
        case 0x08: return "mass storage";
        case 0x09: return "hub";
        case 0x0A: return "CDC data";
        case 0x0B: return "smart card";
        case 0x0D: return "content security";
        case 0x0E: return "video";
        case 0x0F: return "healthcare";
        case 0x10: return "audio/video";
        case 0x11: return "billboard";
        case 0x12: return "USB-C bridge";
        case 0xDC: return "diagnostic";
        case 0xE0: return "wireless";
        case 0xEF: return "miscellaneous";
        case 0xFE: return "application specific";
        case 0xFF: return "vendor specific";
    }
    return "class 0x" + usb_demo_hex(_c, 2);
}

function usb_demo_speed_name(_s)
{
    switch (_s)
    {
        case UsbSpeed.Low: return "low speed";
        case UsbSpeed.Full: return "full speed";
        case UsbSpeed.High: return "high speed";
        case UsbSpeed.Super: return "SuperSpeed";
        case UsbSpeed.SuperPlus: return "SuperSpeed+";
    }
    return "speed ?";
}

function usb_demo_type_name(_t)
{
    switch (_t)
    {
        case UsbTransferType.Control: return "control";
        case UsbTransferType.Isochronous: return "isochronous";
        case UsbTransferType.Bulk: return "bulk";
        case UsbTransferType.Interrupt: return "interrupt";
    }
    return "?";
}

/// n as hexadecimal with at least _digits digits ("0x" not included)
function usb_demo_hex(_n, _digits = 2)
{
    static _hex = "0123456789ABCDEF";
    _n = floor(max(0, _n));
    var _s = "";
    for (var _i = 0; _i < 8; _i++)
    {
        _s = string_char_at(_hex, (_n & 15) + 1) + _s;
        _n = _n >> 4;
        if (_n == 0) break;
    }
    while (string_length(_s) < _digits) _s = "0" + _s;
    return _s;
}

/// "a.bc" from a BCD number (bcdUSB, bcdDevice)
function usb_demo_bcd(_n)
{
    return string((_n >> 8) & 0xFF) + "." + usb_demo_hex(_n & 0xFF, 2);
}

/// The bytes of a buffer range as "01 02 FF ...", at most _max bytes
function usb_demo_buffer_hex(_buf, _offset, _count, _max = 32)
{
    var _s = "";
    for (var _i = 0; _i < min(_count, _max); _i++) _s += usb_demo_hex(buffer_peek(_buf, _offset + _i, buffer_u8), 2) + " ";
    if (_count > _max) _s += "... (" + string(_count) + " bytes)";
    return _s;
}

/// A string descriptor in a buffer (bLength, bDescriptorType = 3, UTF-16LE) as a GML string
function usb_demo_parse_string_descriptor(_buf, _offset, _count)
{
    if (_count < 2 || buffer_peek(_buf, _offset + 1, buffer_u8) != 3) return undefined;
    var _len = min(_count, buffer_peek(_buf, _offset, buffer_u8));
    var _s = "";
    for (var _i = 2; _i + 1 < _len; _i += 2)
    {
        var _c = buffer_peek(_buf, _offset + _i, buffer_u16);
        if (_c == 0) break;
        _s += chr(_c);
    }
    return _s;
}

/// One device line for lists
function usb_demo_device_label(_d)
{
    var _name = (_d.product != "") ? _d.product : ("(" + usb_demo_class_name(_d.class_code) + ")");
    return usb_demo_hex(_d.vendor_id, 4) + ":" + usb_demo_hex(_d.product_id, 4) + "  " + _name
        + (_d.manufacturer != "" ? "  - " + _d.manufacturer : "");
}

/// Adds a line to the demo's event log (newest last, at most 200)
function usb_demo_log(_s)
{
    array_push(global.usb_events, _s);
    if (array_length(global.usb_events) > 200) array_delete(global.usb_events, 0, 1);
    show_debug_message("GMUSB demo: " + _s);
}

/// The open device's callback: every UsbEvent of the demo's handle comes here
function usb_demo_on_event(_e)
{
    var _s = global.usb_session;
    switch (_e.type)
    {
        case UsbEventType.Opened:
            if (is_struct(_s)) { _s.opened = true; if (is_struct(_e.device)) _s.info = _e.device; }
            usb_demo_log("Opened handle " + string(_e.handle));
            break;
        case UsbEventType.Closed:
            if (is_struct(_s)) _s.gone = true;
            usb_demo_log("Closed: " + usb_demo_error_name(_e.error) + " " + _e.message);
            global.usb_message = "the device went away: " + _e.message;
            break;
        case UsbEventType.Error:
            usb_demo_log("Error " + usb_demo_error_name(_e.error) + ": " + _e.message);
            global.usb_message = _e.message;
            break;
    }
}

/// Opens a device for the control page (closes the previous one)
function usb_demo_open(_info)
{
    usb_demo_close();
    var _h = usb_open_path(_info.path, usb_demo_on_event);
    if (!is_numeric(_h) || _h <= 0)
    {
        global.usb_message = "open failed: " + usb_demo_error_name(_h ?? 0) + " " + (usb_last_error() ?? "");
        return false;
    }
    global.usb_session = { handle: _h, info: _info, opened: false, gone: false };
    global.usb_message = "opened " + usb_demo_device_label(_info);
    return true;
}

function usb_demo_close()
{
    var _s = global.usb_session;
    if (is_struct(_s)) usb_close(_s.handle);
    global.usb_session = undefined;
}
