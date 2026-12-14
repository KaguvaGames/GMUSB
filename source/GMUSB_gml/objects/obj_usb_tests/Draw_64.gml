var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(USB_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (usb_demo_header("Tests")) { room_goto(rm_usb_menu); exit; }
draw_set_colour(failed > 0 ? USB_COL_BAD : USB_COL_OK);
draw_text(20, 66, (done ? "done: " : "running: ") + string(passed) + " passed, " + string(failed) + " failed, " + string(skipped) + " skipped");
var _n = array_length(lines), _rows = floor((_gh - 110) / 20);
var _first = max(0, _n - _rows);
for (var _i = _first; _i < _n; _i++)
{
    var _s = lines[_i];
    draw_set_colour(string_pos("FAIL", _s) == 1 ? USB_COL_BAD : (string_pos("PASS", _s) == 1 ? USB_COL_DIM : USB_COL_TEXT));
    draw_text_transformed(20, 96 + (_i - _first) * 20, _s, 0.8, 0.8, 0);
}
