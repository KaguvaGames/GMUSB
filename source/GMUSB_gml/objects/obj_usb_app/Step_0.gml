usb_demo_fit_gui();
if (!started)
{
    started = true;
    if (GMUSB_AUTOTEST) room_goto(rm_usb_tests);
}
