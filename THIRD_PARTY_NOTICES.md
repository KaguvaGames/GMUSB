# Third-party notices

## libusb 1.0.30

- Used by: the Windows, macOS and Linux builds (not Android, not HTML5).
- Source: the official release `libusb-1.0.30.tar.bz2` from https://github.com/libusb/libusb/releases, vendored
  unmodified in `source/GMUSB_gml/extensions/GMUSB/source/third_party/libusb/libusb` (only the `os/` backends GMUSB
  does not build were removed). `third_party/libusb/config/` holds GMUSB's `config.h` for each OS.
- Licence: **GNU Lesser General Public License 2.1 or later**. Full text: `third_party/libusb/COPYING`. Authors:
  `third_party/libusb/AUTHORS`.

Copyright © 2001 Johannes Erdfelt, © 2007-2009 Daniel Drake, © 2010-2012 Peter Stuge, © 2008-2016 Nathan Hjelm,
© 2009-2013 Pete Batard, © 2009-2013 Ludovic Rousseau, © 2010-2012 Michael Plante, © 2011-2013 Hans de Goede,
© 2012-2013 Martin Pieuchot, © 2012-2013 Toby Gray, © 2013-2018 Chris Dickens, and the other authors listed in
`AUTHORS`.

### How GMUSB meets the LGPL

- libusb is built as its own shared library (`libusb-1.0.dll`, `libusb-1.0.dylib`, `libusb-1.0.so`) and GMUSB links
  to it dynamically. `GMUSB.dll` / `libGMUSB.dylib` / `libGMUSB.so` contain no libusb code.
- A player can replace that file with their own build of libusb 1.0.30 (or a compatible later 1.0.x): build it from
  the release above (or `cmake --build` this repository, target `gmusb_libusb`) and put it next to the game's
  executable (Windows, Linux) or in the app's `Contents/Resources` / `@rpath` (macOS, install name
  `@rpath/libusb-1.0.dylib`).
- **A game that ships GMUSB on desktop** must keep libusb as that separate file, ship the LGPL text (`COPYING`) and
  this notice with the game (e.g. in a licences folder or the credits), and tell players where the libusb source is
  (the URL above). Nothing else of the game has to be opened.
