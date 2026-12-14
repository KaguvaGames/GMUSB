var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(USB_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
usb_demo_header("GMUSB devices", false);

draw_set_colour(USB_COL_DIM);
draw_text(20, 66, (usb_get_version() ?? "extension not loaded") + "   |   " + usb_demo_platform()
    + "   |   supported: " + string(usb_is_supported() ?? false) + "   |   hot-plug: " + (watching ? "on" : "off")
    + "   |   " + string(array_length(global.usb_devices)) + " device(s)");

// The tree
var _n = array_length(rows);
var _top = 96, _row = 26, _visible = max(1, floor((_gh - _top - 230) / _row));
scroll = clamp(scroll, 0, max(0, _n - _visible));
if (array_length(global.usb_devices) == 0)
{
    draw_set_colour(USB_COL_WARN);
    draw_text(20, _top, (usb_demo_platform() == "HTML5" || usb_demo_platform() == "Android")
        ? "No device allowed yet: press Request access" : "No USB device found");
}
for (var _i = scroll; _i < min(_n, scroll + _visible); _i++)
{
    var _r = rows[_i];
    var _y = _top + (_i - scroll) * _row;
    var _x = 16 + _r.depth * 28;
    if (_r.kind == 0)
    {
        var _hot = point_in_rectangle(usb_demo_mx(), usb_demo_my(), 16, _y, _gw - 16, _y + _row - 3);
        if (_hot && device_mouse_check_button_released(0, mb_left))
        {
            selected = _r.device.path;
            if (variable_struct_exists(expanded, selected)) variable_struct_remove(expanded, selected);
            else expanded[$ selected] = true;
        }
        draw_set_colour(_r.device.path == selected ? USB_COL_BTN_ON : (_hot ? USB_COL_BTN : USB_COL_ROW));
        draw_rectangle(16, _y, _gw - 16, _y + _row - 3, false);
        draw_set_colour(_r.device.has_access ? USB_COL_TEXT : USB_COL_WARN);
    }
    else draw_set_colour(_r.depth >= 3 ? USB_COL_DIM : USB_COL_TEXT);
    draw_text_transformed(_x + 6, _y + 3, _r.text, 0.9, 0.9, 0);
}

// Buttons
var _by = _gh - 190;
var _sel = undefined;
for (var _k = 0; _k < array_length(global.usb_devices); _k++) if (global.usb_devices[_k].path == selected) _sel = global.usb_devices[_k];
if (usb_demo_button(20, _by, 200, 50, "Request access"))
{
    var _r2 = usb_request_access(0, 0, -1, function(_res)
    {
        global.usb_message = "access: " + (_res.success ? "granted" : "not granted") + ", "
            + string(array_length(_res.devices)) + " device(s) listed"
            + (_res.error != UsbError.Ok ? " (" + usb_demo_error_name(_res.error) + " " + _res.message + ")" : "");
        global.usb_refresh = true;
    });
    if (_r2 != UsbError.Ok) global.usb_message = "usb_request_access: " + usb_demo_error_name(_r2) + " " + (usb_last_error() ?? "");
}
if (usb_demo_button(230, _by, 200, 50, "Strings: " + (global.usb_with_strings ? "on" : "off"), global.usb_with_strings))
{
    global.usb_with_strings = !global.usb_with_strings;
    global.usb_refresh = true;
}
if (usb_demo_button(440, _by, 160, 50, "Refresh")) global.usb_refresh = true;
if (usb_demo_button(610, _by, 240, 50, "Open: control transfers", false, is_struct(_sel)))
{
    if (usb_demo_open(_sel)) room_goto(rm_usb_control);
}
if (usb_demo_button(860, _by, 160, 50, "Run tests")) room_goto(rm_usb_tests);
if (usb_demo_button(1030, _by, 200, 50, "Expand all"))
{
    if (variable_struct_names_count(expanded) > 0) expanded = {};
    else for (var _j = 0; _j < array_length(global.usb_devices); _j++) expanded[$ global.usb_devices[_j].path] = true;
}

// Hot-plug log
draw_set_colour(USB_COL_DIM);
var _ev = global.usb_events, _ne = array_length(_ev);
for (var _m = max(0, _ne - 4); _m < _ne; _m++) draw_text_transformed(20, _gh - 130 + (_m - max(0, _ne - 4)) * 22, _ev[_m], 0.85, 0.85, 0);
usb_demo_footer();
