# GMUSB

Raw USB devices for GameMaker: list every device with its configurations, interfaces and endpoints, watch devices come
and go, open them, claim interfaces, and talk to them with control, bulk and interrupt transfers, either synchronously
with a timeout or asynchronously into your own buffers with a callback. For custom boards (vendor-class firmware on an
RP2040, STM32, ESP32-S3...), lab and test equipment, LED controllers, DFU-style bootloaders, and reading any device's
descriptors.

Built on [libusb](https://libusb.info) 1.0.30 on desktop, the USB host API on Android and WebUSB in the browser. The
function names follow libusb's (`usb_control_transfer`, `usb_claim_interface`, `usb_clear_halt`...).

## When to use it

**A good choice for:**

- Your own USB board, lab equipment or light controllers that need raw USB messages from the game.
- Reading what any USB device says about itself, and noticing when one is plugged in or pulled out.

**Better with something else:**

- Controllers, wheels and other HID devices: GMHID opens them without installing a driver.
- Arduino boards and serial adapters: use GMAsio on computers and UsbSerialForAndroid on Android.
- Players with a device you didn't make: on Windows it may need another driver installed first, and iPhones have no raw USB.

## Which extension for which device

| The device is... | Use | Why |
|---|---|---|
| HID: gamepads, joysticks, keyboards, custom HID boards | **GMHID** | The OS already has a driver for it; HID works without installing anything, and browsers block HID interfaces in WebUSB. |
| A serial port: USB-serial adapters (FTDI, CP210x, CH340), Arduino, CDC-ACM boards | **GMAsio** (desktop) / **UsbSerialForAndroid** (Android) | You want bytes over a COM / tty port with a baud rate, not endpoints. |
| Anything else that speaks USB: vendor-class (0xFF) firmware, WinUSB devices, bootloaders, instruments | **GMUSB** | You talk to its endpoints yourself. |

GMUSB can also open a HID or CDC device, but there the OS driver usually holds the interface: on Windows it cannot be
claimed, on macOS a claim is refused, on Linux GMUSB has to detach the kernel driver (the keyboard or the serial port
then stops working until it is released). Use the extension made for that class.

## Platforms

| Platform | Source | Built | Autotest (no special hardware) |
|---|---|---|---|
| Windows | libusb (WinUSB backend; UsbDk if installed) | `GMUSB.dll` + `libusb-1.0.dll` (x64, MSVC) | **72 passed**, 0 failed, 9 skipped: no device on the test PC has WinUSB, so the open / transfer steps were skipped |
| macOS | libusb (IOKit) | `libGMUSB.dylib` + `libusb-1.0.dylib` (universal x86_64 + arm64) | **125 passed**, 0 failed, 4 skipped, with a real device (sync and async control transfers, strings, cancel, close) |
| Linux | libusb (usbfs + netlink) | `libGMUSB.so` + `libusb-1.0.so` (x64, built on Ubuntu 22.04) | **204 passed**, 0 failed with a virtual USB device (Ubuntu 24.04): every transfer type, stalls, kernel drivers, reset, pulling it out; 75 passed, 9 skipped without the udev rule; 69 passed, 10 skipped with no USB bus. No real device yet |
| Android | USB host API (`AndroidSource/Java/GMUSB.java`) | Autotest APK builds (`GMUSB.java` compiles; runtime 2024.14.4.268) | not run (needs a phone with USB OTG and a device) |
| HTML5 | WebUSB (`GMUSB.js`): Chrome, Edge, Opera; https or localhost | yes | **120 passed**, 0 failed, 2 skipped with the simulated device (`?usb_mock=1`); **68 passed**, 0 failed, 6 skipped without it (no device can be granted in headless Edge) |
| iOS | not supported (iOS gives apps no raw USB access) | - | - |

## Quick start

```gml
// Create: open a vendor-class board (VID 0x1209, PID 0x0001) and claim its interface 0
board = usb_open(0x1209, 0x0001, "", function(_e)
{
    if (_e.type == UsbEventType.Closed) show_debug_message("board gone: " + _e.message);
    if (_e.type == UsbEventType.Error)  show_debug_message("board error: " + _e.message);
});
if (board > 0) usb_claim_interface(board, 0);
rx = buffer_create(64, buffer_fixed, 1);

// read the device descriptor (18 bytes) with a standard control request
var _desc = buffer_create(18, buffer_fixed, 1);
var _in_std_dev = UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device;
var _n = usb_control_transfer(board, _in_std_dev, UsbRequest.GetDescriptor, UsbDescriptorType.Device << 8, 0, _desc, 0, 18, 1000);

// send 4 bytes to bulk OUT 0x01, then wait for the answer on bulk IN 0x81 without blocking the game
var _tx = buffer_create(4, buffer_fixed, 1);
buffer_write(_tx, buffer_u32, 0xC0FFEE);
usb_bulk_transfer(board, 0x01, _tx, 0, 4, 500);
usb_bulk_transfer_async(board, 0x81, rx, 0, 64, 1000, function(_r)
{
    if (_r.error == UsbError.Ok) show_debug_message("got " + string(_r.length) + " bytes");
    else show_debug_message("read ended: " + string(_r.error) + " " + _r.message);
});

// Clean Up
usb_close(board);   // running transfers end with Cancelled, their callbacks still run once
```

On Android and in the browser, first ask the player for the device (from a button press in the browser):

```gml
usb_request_access(0x1209, 0, -1, function(_r) { if (_r.success) board = usb_open_path(_r.devices[0].path, on_event); });
```

## API

Every function that can fail returns a `UsbError` (negative) and leaves a sentence in `usb_last_error()`. Handles and
transfer ids are positive.

### General

| Function | |
|---|---|
| `usb_get_version()` | `"GMUSB 1.0.0 (libusb 1.0.30, Windows)"` |
| `usb_is_supported()` | false where raw USB is not available (browser without WebUSB, phone without USB host) |
| `usb_last_error()` | why the last call failed |
| `usb_shutdown()` | closes everything, ends every running transfer with Cancelled, stops the watcher. GMUSB starts again on the next call. |
| `usb_get_open_count()`, `usb_get_pending_count()` | open handles, running async transfers |
| `usb_set_log_level(level)` | libusb's own log (0 none ... 4 debug) on desktop |

### Finding devices

| Function | |
|---|---|
| `usb_enumerate(vid, pid, with_strings)` | array of `UsbDeviceInfo`; 0 = any. `with_strings` adds the manufacturer / product / serial the system knows, and opens each device it may open briefly to read its other names and to fill `has_access` |
| `usb_watch(callback, interval_ms)` | `DeviceAdded` / `DeviceRemoved` events (`UsbEvent` with `device`). Desktop polls every `interval_ms` (100-10000, 0 = 500); Android and the browser use the system's events. |
| `usb_unwatch()` | |
| `usb_request_access(vid, pid, class_code, callback)` | Android: the permission dialog for each matching device; browser: the device chooser (needs a click). Desktop: answers at once with the matching devices (`AccessDenied` when none of them can be opened: driver, udev rule). The callback gets one `UsbAccessResult` (`success`, `error`, `message`, `devices`). `class_code` -1 = any. |
| `usb_has_access(path)` | can the game open it without asking? On Linux it says whether the udev rule is there; always true on Windows and macOS (only opening tells) |

`UsbDeviceInfo`: `path`, `vendor_id`, `product_id`, `class_code`, `subclass_code`, `protocol_code`, `usb_version`
(BCD, 0x0200 = USB 2.0), `release_number` (BCD), `manufacturer`, `product`, `serial_number`, `bus_number`, `address`,
`bus_speed` (`UsbSpeed`), `max_packet_size0`, `active_configuration`, `configurations` (array of `UsbConfigurationInfo`:
`value`, `name`, `attributes`, `max_power_ma`, `interfaces`), `has_access`. Each `UsbInterfaceInfo` is one alternate
setting: `number`, `alternate_setting`, `class_code`, `subclass_code`, `protocol_code`, `name`, `endpoints`. Each
`UsbEndpointInfo`: `address` (0x81 = IN 1), `number`, `is_in`, `transfer_type` (`UsbTransferType`), `max_packet_size`,
`interval`.

### Opening

| Function | |
|---|---|
| `usb_open(vid, pid, serial, callback)`, `usb_open_path(path, callback)` | a handle; the callback gets `Opened` (with the device), `Closed` (unplugged, with `Disconnected`) and `Error` events |
| `usb_close(handle)`, `usb_is_open(handle)`, `usb_get_device_info(handle)` | |
| `usb_get_string_descriptor(handle, index)` | a string descriptor as text (first language) |
| `usb_get_configuration`, `usb_set_configuration(handle, value)` | |
| `usb_claim_interface`, `usb_release_interface(handle, number)` | claim before using an interface's endpoints: a transfer on any other endpoint answers `NotFound`, on every platform |
| `usb_set_interface_alt_setting(handle, number, alt)` | |
| `usb_kernel_driver_active`, `usb_detach_kernel_driver`, `usb_attach_kernel_driver`, `usb_set_auto_detach_kernel_driver` | Linux; auto-detach is on by default |
| `usb_clear_halt(handle, endpoint)`, `usb_reset_device(handle)` | |

### Transfers

| Function | |
|---|---|
| `usb_control_transfer(handle, request_type, request, value, index, buffer, offset, length, timeout_ms)` | bytes moved, or an error. IN requests write into `buffer` at `offset`; OUT requests send from it. |
| `usb_bulk_transfer` / `usb_interrupt_transfer(handle, endpoint, buffer, offset, length, timeout_ms)` | the endpoint address says the direction (0x81 IN, 0x01 OUT); timeout 0 = wait forever |
| `usb_get_last_transferred(handle)` | bytes moved by the last synchronous transfer, also when it timed out part way |
| `usb_control_transfer_async(..., timeout_ms, callback)`, `usb_bulk_transfer_async`, `usb_interrupt_transfer_async` | a transfer id at once; the callback gets one `UsbTransferResult` (`transfer_id`, `handle`, `transfer_type`, `endpoint`, `error`, `message`, `length`, `offset`, `requested`) |
| `usb_cancel_transfer(transfer_id)` | the callback then gets `Cancelled` (or `Ok` if it finished first) |

`request_type` is `UsbDirection | UsbRequestKind | UsbRecipient`; `UsbRequest` and `UsbDescriptorType` name the
standard requests and descriptors.

**Callbacks run exactly once.** Every async call answers its callback once, on a later frame: when it completes,
fails, times out, is cancelled, when the handle is closed, at `usb_shutdown`, and also when the call itself is
refused (bad handle, bad arguments: then `transfer_id` is 0 and the function returns the error).

**Async buffers:** IN data is written straight into your buffer while the transfer runs (desktop) or when it
completes. Don't delete or resize the buffer before its callback ran.

### Errors

`UsbError`: `Ok`, `InvalidHandle`, `InvalidArgument`, `NotFound`, `AccessDenied`, `OpenFailed`, `IoFailed`,
`Disconnected`, `Unsupported`, `Busy`, `Timeout`, `Stall`, `Overflow`, `Cancelled`, `NotReady`, `NoDriver`,
`NoActivity` (Android: no activity yet).

## Platform notes

### Windows: drivers

libusb talks to devices through **WinUSB**. A device that has no WinUSB driver can be listed (ids, descriptors from
Windows' cache) but `usb_open` answers `NoDriver` / `AccessDenied` with the reason.

- **Your own firmware:** give it **Microsoft OS 2.0 descriptors** (a `MS_OS_20` BOS capability with the WinUSB
  compatible ID). Windows 8.1 and later then install WinUSB by themselves when the device is plugged in: the player
  installs nothing. TinyUSB, the Pico SDK and most vendor stacks have an example.
- **Someone else's device:** install WinUSB for it with [Zadig](https://zadig.akeo.ie) (once per device, needs admin
  rights). Don't do this for a device the OS uses (keyboard, mouse, disk, webcam, headset): it stops working in
  Windows until the driver is changed back.
- `with_strings` asks for the names of devices without WinUSB too, but some (mostly built-in ones that sleep) don't
  answer: their names stay empty.
- If the user installed [UsbDk](https://github.com/daynix/UsbDk), libusb uses it too.

Ship `libusb-1.0.dll` next to `GMUSB.dll` (the extension does this for you).

### Linux: permissions

Device nodes (`/dev/bus/usb/BBB/DDD`) belong to root. Give the player access with a udev rule, e.g.
`/etc/udev/rules.d/70-mydevice.rules` (the number must be below 73 for `uaccess` to work):

```
SUBSYSTEM=="usb", ATTRS{idVendor}=="1209", ATTRS{idProduct}=="0001", TAG+="uaccess"
```

then `sudo udevadm control --reload-rules && sudo udevadm trigger`, or plug the device in again. Without it the device
is still listed with its names, `has_access` is false and `usb_open` answers `AccessDenied` with that hint. `usb_watch`
waits up to half a second for udev before it sends `DeviceAdded`, so the game can open the device right away. GMUSB detaches a kernel driver when it claims an interface and gives
it back on release / close (`usb_set_auto_detach_kernel_driver`).

`libGMUSB.so` and `libusb-1.0.so` need glibc 2.34 (Ubuntu 22.04 or later) and no other package. A machine without any
USB bus (many virtual machines) is fine: the list is empty.

### macOS

No driver or permission is needed for vendor-class devices. macOS keeps HID, mass storage, audio and some other
interfaces for itself: claiming them answers `AccessDenied` (use GMHID for HID).

### Android

- The device must be plugged into a phone that supports USB host (OTG).
- `usb_request_access` shows the system dialog once per device; until the player allows it, the device is listed
  with `has_access` false and opening it answers `AccessDenied`. A `USB_DEVICE_ATTACHED` intent filter with a device
  filter in your manifest makes the choice permanent.
- `bus_speed` is `Unknown`; `usb_version` / `max_packet_size0` are filled once the device is open.
- `usb_claim_interface` takes the interface from a kernel driver when auto-detach is on (the default); the detach
  functions answer `Unsupported`.
- Async bulk / interrupt transfers use `UsbRequest` (Android 8+: real cancel). Async control transfers, and bulk /
  interrupt before Android 8, run on a worker thread and cannot be stopped early.
- Android reports a failed transfer with no reason: GMUSB calls it `Timeout` when it took the whole timeout, else
  `IoFailed`. `usb_reset_device` answers `Unsupported`.

### HTML5 (WebUSB)

- Chrome, Edge and Opera on desktop and Chrome on Android, on https or localhost. Firefox and Safari have no WebUSB.
- The page only sees devices the player picked in the browser's chooser: `usb_request_access` from a click or key
  press. Picked devices come back on the next visit. Paths look like `webusb:1`.
- **Everything is asynchronous.** Synchronous transfers and `usb_get_string_descriptor` answer `Unsupported`: use the
  `_async` transfers. `usb_open` gives a handle at once and an `Opened` event when the device is open.
  `usb_set_configuration`, `usb_claim_interface`, `usb_release_interface`, `usb_set_interface_alt_setting`,
  `usb_clear_halt` and `usb_reset_device` check what they can, return `Ok` and run in order; a failure comes as an
  `Error` event. Transfers started after them wait for them.
- **WebUSB cannot cancel one transfer.** `usb_cancel_transfer` and an async timeout answer the callback at once
  (`Cancelled` / `Timeout`), but the browser keeps the request running: what the device sends for it later is dropped,
  and a later IN transfer on that endpoint waits behind it. Prefer timeout 0 for IN endpoints you read in a loop;
  `usb_close` stops everything.
- No bus number, address, speed, `bmAttributes`, `bMaxPower` or endpoint interval (`-1` / `0`).
- Browsers block protected classes (HID, mass storage, audio, video, smart cards...).
- Add `?usb_mock=1` to the page's URL for a simulated device (1209:0001 "GMUSB Mock loopback": interface 0 with bulk
  0x01 OUT / 0x81 IN that echo), handy for testing a game's code without hardware.

### HTML5 and extgen (why `GMUSB_web` and a patch exist)

The script `GMUSB_web` (part of the extension: copy it with `GMUSB_API`) wraps the dispatcher's invocation handler in
a GML function and clears the return buffers, and `tools/patch_extcore_web.pl` patches `ExtensionCore_api.gml` so that
callbacks are told apart in the browser. **Run the patch again after every extgen run.**

## Demo

`source/GMUSB_gml/GMUSB.yyp`:

- **Devices** (`rm_usb_menu`): the device tree (device → configurations → interfaces → endpoints), refreshed live with
  `usb_watch`, strings on / off, *Request access* (Android / browser), and open the selected device on the control
  page.
- **Control transfers** (`rm_usb_control`): read the device descriptor, the full configuration descriptor (walked and
  printed), the language list and any string descriptor, `GET_STATUS`, and a request editor for any control
  request (direction, kind, recipient, request, value, index, length), synchronously or asynchronously.

### Autotest

The `Autotest` configuration (`GMUSB_AUTOTEST`) runs `rm_usb_tests`: library, enumeration and every field of every
device, error paths (bad arguments, bad handles, devices that are not there), async calls on bad handles (callback
exactly once), the hot-plug watcher, access requests; then, on the first device that opens, standard requests sync
and async (device / configuration / string descriptors, `GET_STATUS`, offsets, short reads, bad arguments), claiming
an interface and reading its IN endpoint (sync with a timeout, async with a timeout, async cancelled), cancel, close
with a transfer running, and `usb_shutdown` / start again. It never sends anything but standard IN requests to a
real device. It logs `GMUSB: PASS|FAIL|SKIP ...` and `gmusb_autotest_log.txt` in the save folder, ending with
`RESULT n passed, m failed, k skipped`.

- Windows: `tools/windows/usb_build.ps1` builds; `usb_task.ps1` runs `usb_run.ps1` as a scheduled task in the desktop
  session (`sync_to_pc.sh` copies the repo to a test PC).
- Linux: build the libraries (`tools/linux/sync_build.sh` does it on the test VM) and the game, then
  `bash tools/linux/run_virtual.sh <name> [norule]` runs it with a virtual USB device: `tools/linux/virtual_usb.py`
  plugs one into the kernel's USB/IP host controller (`vhci_hcd`; needs sudo). The autotest then also checks bulk loopback,
  stalls, overflow, alternate settings, kernel drivers, reset and pulling the device out; `norule` runs it without the
  udev rule, to check the `AccessDenied` path.
- macOS: `bash tools/mac/usb_run_mac.sh` (builds the dylibs, Igor, runs the app).
- HTML5: `bash tools/web/run_web.sh [work]` builds, serves and runs it in headless Edge; `QUERY='?usb_mock=1'` for the
  simulated device.
- Android: `tools/android/build_android.ps1 -Config Autotest` builds the APK.

Checks that need a person and a device are in [docs/HARDWARE_CHECKLIST.md](docs/HARDWARE_CHECKLIST.md).

## Building

Generated with [extgen](https://github.com/YoYoGames/GM-ExtensionGenerator) from
`source/GMUSB_gml/extensions/GMUSB/source/spec.gmidl`. Hand written: `spec.gmidl`, `src/native` (desktop),
`third_party/CMakeLists.txt` (libusb build), `AndroidSource/Java/GMUSB.java`, `GMUSB.js` (HTML5) and `GMUSB_web`.
Everything else (`code_gen/`, `GMUSB_API`, `ExtensionCore_api`, the function list in `GMUSB.yy`,
`AndroidSource/Java/code_gen`, CMake presets) is regenerated by `extgen --config config.json`; then run
`perl tools/patch_extcore_web.pl source/GMUSB_gml/scripts/ExtensionCore_api/ExtensionCore_api.gml` and check that the
libusb file entries in `GMUSB.yy` are still there.

libusb 1.0.30 is vendored in `third_party/libusb` (the official release, `os/` trimmed to the backends used) and built
as its **own shared library**, never linked statically (LGPL, see below). Its optional Windows hot-plug code is left
out; GMUSB polls instead.

From `source/GMUSB_gml/extensions/GMUSB/source`:

| Target | Command | Output |
|---|---|---|
| Windows | `cmake --preset win-x64-release` then `cmake --build --preset win-x64-release` | `GMUSB.dll`, `libusb-1.0.dll` |
| macOS | `cmake --preset macos-release` then `cmake --build --preset macos-release` | `libGMUSB.dylib`, `libusb-1.0.dylib` (universal, `@rpath`; links IOKit, CoreFoundation, Security) |
| Linux | `cmake --preset linux-clang-x64-release` then `cmake --build --preset linux-clang-x64-release` | `libGMUSB.so`, `libusb-1.0.so` (no libudev needed: netlink) |
| Android | nothing to build: GameMaker compiles the Java | |

## Support

GMUSB is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

GMUSB: free to use, also in games you sell. Your game's credits must say "Uses GMUSB by Kaguva Games". See [LICENSE](LICENSE).

libusb is under the **GNU LGPL 2.1** (see `THIRD_PARTY_NOTICES.md` and `third_party/libusb/COPYING`). GMUSB links it
dynamically: it ships as a separate `libusb-1.0.dll` / `libusb-1.0.dylib` / `libusb-1.0.so` that a player can replace
with their own build of the same version. Games that ship GMUSB on desktop must keep it that way (don't merge libusb
into `GMUSB.dll`), include the LGPL text and the libusb notice, and say where the libusb source is (the libusb
release, or this repository's `third_party/libusb`). The Android and HTML5 builds do not contain libusb.
