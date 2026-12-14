/// The demo's persistent controller (first instance of the first room)
global.usb_message = usb_get_version() ?? "GMUSB is not loaded on this platform";
global.usb_events = [];
global.usb_session = undefined;   // the device the Control page uses (usb_demo_open)
global.usb_devices = [];
global.usb_refresh = true;
global.usb_with_strings = true;
display_set_gui_size(1280, 720);
started = false;
