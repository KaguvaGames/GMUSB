# Hardware checklist

What the autotests cannot cover: they need a person, a device, or a driver change on a machine. Tick each one on the
platform you ship. Run the demo (`GMUSB.yyp`, config Default) unless a step says otherwise.

Good test devices: any **WinUSB / vendor-class board** (a Raspberry Pi Pico with the TinyUSB `webusb_serial` or
`vendor` example, an STM32 / ESP32-S3 with a vendor interface) gives bulk endpoints that GMUSB can claim on every
platform. For control transfers alone, any USB device works (a flash drive, a mouse): the autotest only sends standard
IN requests to it.

## Every platform

- [ ] Devices page lists the device with the right VID:PID, names and serial (strings on), and its configurations,
      interfaces and endpoints match `lsusb -v` / USB Device Tree Viewer / System Information.
- [ ] Unplug and plug the device: `DeviceRemoved` / `DeviceAdded` appear in the log within a second, the tree updates.
- [ ] Open it on the control page: device descriptor, configuration descriptor (walk matches the tree), language list
      and the product string read the same in sync and async mode.
- [ ] Unplug the device while it is open: the page shows `Closed` with `Disconnected`, nothing freezes, a transfer
      running at that moment calls back once (`Disconnected` / `IoFailed`).
- [ ] Vendor board: claim its interface, bulk OUT then bulk IN (loopback firmware) with sync and async transfers;
      an async IN with timeout 0 waits, `usb_cancel_transfer` ends it with `Cancelled`.
- [ ] Autotest (config Autotest) with the vendor board plugged in: 0 failed, and steps 8-12 not skipped.

## Windows

- [ ] Without WinUSB: `usb_open` answers `NoDriver` / `AccessDenied` and the message names Zadig.
- [ ] After installing WinUSB with Zadig (ask first: this replaces the device's driver), the device opens and the
      autotest runs steps 8-12. Put the old driver back afterwards (Device Manager → Roll back / uninstall).
- [ ] A board with Microsoft OS 2.0 descriptors gets WinUSB by itself on first plug (no Zadig) and opens.
- [ ] The exported game (zip / installer) holds both `GMUSB.dll` and `libusb-1.0.dll` and runs on a PC that never had
      GameMaker or libusb installed.

## macOS

- [ ] The vendor board's interface claims (`Ok`); a HID interface answers `AccessDenied` (already seen on the test Mac
      with a UGREEN receiver, 2026-12-09).
- [ ] The exported `.app` holds `libusb-1.0.dylib` and loads it (`otool -L libGMUSB.dylib` shows
      `@rpath/libusb-1.0.dylib`).

## Linux

Both checks pass with a virtual device (`tools/linux/run_virtual.sh`, 2026-12-12); they remain for a real one.

- [ ] Without a udev rule: `usb_open` answers `AccessDenied` and the message names the udev rule.
- [ ] With the rule from the README: the device opens; claiming an interface with a kernel driver detaches it and
      `usb_release_interface` / `usb_close` gives it back (check with `lsusb -t`).

## Android (phone with USB OTG; ask the owner before using a phone)

- [ ] *Request access* shows the system dialog for each matching device; allow → `has_access` true; deny → the
      callback has `AccessDenied`. The callback runs once either way.
- [ ] Rotate the phone and send the app to the background while the dialog is open: no crash, one callback.
- [ ] Control page works (sync and async); vendor board bulk loopback works; cancel of an async IN ends `Cancelled`
      (Android 8+).
- [ ] Unplug while open: `Closed` + `DeviceRemoved`.
- [ ] Autotest APK (`tools/android/build_android.ps1 -Config Autotest`): 0 failed; read
      `adb logcat | grep GMUSB`.

## HTML5 (Chrome / Edge, https or localhost)

- [ ] *Request access* (a click) opens the browser's chooser; picking the board → the callback has it; closing the
      chooser → `AccessDenied` "closed the chooser".
- [ ] Reload the page: the picked board is listed without asking again.
- [ ] Control page (async only): descriptors and strings read correctly.
- [ ] Vendor board: claim, async bulk OUT then IN loopback; unplug → `Closed`.
- [ ] A HID device is refused by the browser (protected class): the `Error` event says why.
