var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(USB_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (usb_demo_header("Control transfers")) { usb_demo_close(); room_goto(rm_usb_menu); exit; }
var _s = global.usb_session;
if (!is_struct(_s)) exit;

draw_set_colour(_s.gone ? USB_COL_BAD : USB_COL_TEXT);
draw_text(20, 66, "handle " + string(_s.handle) + "   " + usb_demo_device_label(_s.info) + "   at " + _s.info.path
    + (_s.gone ? "   (gone)" : (_s.opened ? "" : "   (opening...)")) + "   pending: " + string(pending));

// Standard requests
var _y = 96;
if (usb_demo_button(20, _y, 210, 40, "Device descriptor")) read_device_descriptor();
if (usb_demo_button(240, _y, 230, 40, "Configuration descr.")) read_config_descriptor();
if (usb_demo_button(480, _y, 150, 40, "Languages")) read_languages();
if (usb_demo_button(640, _y, 170, 40, "Strings 1-8")) for (var _i = 1; _i <= 8; _i++) read_string(_i);
if (usb_demo_button(820, _y, 150, 40, "Get status"))
    send("GET_STATUS device", UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device, UsbRequest.GetStatus, 0, 0, 2);
if (usb_demo_button(980, _y, 150, 40, use_async ? "Mode: async" : "Mode: sync", use_async, usb_demo_platform() != "HTML5"))
    use_async = !use_async;
if (usb_demo_platform() == "HTML5") use_async = true;   // WebUSB has no synchronous transfers

// Request editor: bmRequestType, bRequest, wValue, wIndex, wLength
_y = 150;
draw_set_colour(USB_COL_PANEL);
draw_rectangle(16, _y, _gw - 16, _y + 92, false);
draw_set_colour(USB_COL_DIM);
draw_text(24, _y + 6, "custom request   bmRequestType 0x" + usb_demo_hex(req.dir | req.kind | req.recipient) + "   bRequest 0x" + usb_demo_hex(req.request)
    + "   wValue 0x" + usb_demo_hex(req.value, 4) + "   wIndex 0x" + usb_demo_hex(req.index, 4) + "   wLength " + string(req.length));
var _bx = 24, _by = _y + 40;
if (usb_demo_button(_bx, _by, 80, 40, req.dir == UsbDirection.In ? "IN" : "OUT")) req.dir = (req.dir == UsbDirection.In) ? UsbDirection.Out : UsbDirection.In;
_bx += 90;
var _kinds = ["standard", "class", "vendor"];
if (usb_demo_button(_bx, _by, 120, 40, _kinds[req.kind >> 5])) req.kind = (((req.kind >> 5) + 1) mod 3) << 5;
_bx += 130;
var _recips = ["device", "interface", "endpoint", "other"];
if (usb_demo_button(_bx, _by, 120, 40, _recips[req.recipient])) req.recipient = (req.recipient + 1) mod 4;
_bx += 140;
var _fields = [["request", 1, 255], ["value", 1, 0xFFFF], ["index", 1, 0xFFFF], ["length", 8, 4096]];
for (var _f = 0; _f < array_length(_fields); _f++)
{
    var _name = _fields[_f][0], _step = _fields[_f][1], _max = _fields[_f][2];
    var _v = req[$ _name];
    if (_name == "value") _step = keyboard_check(vk_shift) ? 0x100 : 1;
    if (usb_demo_button(_bx, _by, 36, 40, "-")) _v = max(0, _v - _step);
    draw_set_colour(USB_COL_TEXT);
    draw_text(_bx + 44, _by + 10, _name);
    if (usb_demo_button(_bx + 110, _by, 36, 40, "+")) _v = min(_max, _v + _step);
    req[$ _name] = _v;
    _bx += 160;
}
if (usb_demo_button(_gw - 140, _by, 110, 40, "Send"))
    send("custom 0x" + usb_demo_hex(req.dir | req.kind | req.recipient) + "/0x" + usb_demo_hex(req.request), req.dir | req.kind | req.recipient,
        req.request, req.value, req.index, req.length);

// Results
var _top = 256, _rows = floor((_gh - _top - 40) / 20), _n = array_length(results);
for (var _r = max(0, _n - _rows); _r < _n; _r++)
{
    var _line = results[_r];
    draw_set_colour(string_pos("    ", _line) == 1 ? USB_COL_DIM : USB_COL_TEXT);
    draw_text_transformed(20, _top + (_r - max(0, _n - _rows)) * 20, _line, 0.8, 0.8, 0);
}
usb_demo_footer();
