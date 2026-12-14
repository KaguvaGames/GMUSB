// usb_enumerate builds many structs (and with strings opens every device): refresh every 3 s or on hot-plug
if (--refresh <= 0 || global.usb_refresh)
{
    refresh = 180;
    global.usb_refresh = false;
    global.usb_devices = usb_enumerate(0, 0, global.usb_with_strings) ?? [];
}
build_rows();
if (mouse_wheel_down()) scroll += 3;
if (mouse_wheel_up()) scroll = max(0, scroll - 3);
