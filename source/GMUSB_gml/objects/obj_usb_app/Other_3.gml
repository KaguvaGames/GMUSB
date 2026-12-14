/// Game End: GMUSB closes everything by itself (usb_shutdown is its finish function); calling it again is harmless
usb_demo_close();
usb_shutdown();
