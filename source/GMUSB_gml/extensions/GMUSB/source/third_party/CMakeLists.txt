cmake_minimum_required(VERSION 3.18)

# =============================================================================
# GMUSB third_party: libusb 1.0.30 (https://libusb.info, LGPL-2.1-or-later).
#
# libusb is LGPL, so it is NOT compiled into GMUSB's own library: it is built here as its own shared library
#   Windows: libusb-1.0.dll      macOS: libusb-1.0.dylib (universal)      Linux: libusb-1.0.so
# which GMUSB links dynamically and which ships beside it in the extension folder (the extension's .yy lists it).
# A game can swap in another build of libusb-1.0 with the same ABI (LGPL section 6). See THIRD_PARTY_NOTICES.md.
#
#   Windows: WinUSB / libusbK / UsbDK backends (windows_winusb.c, windows_usbdk.c) (libusb's optional Windows hot-plug is off: GMUSB polls)
#   macOS:   IOKit (darwin_usb.c)
#   Linux:   usbfs + netlink hot-plug (no libudev dependency)
#   Android, iOS, HTML5: not used (Android is Java with the USB host API, HTML5 is WebUSB, iOS has no USB access)
# =============================================================================

enable_language(C)
add_library(ext_third_party INTERFACE)

set(LIBUSB_VERSION "1.0.30")
set(LIBUSB_ROOT "${CMAKE_CURRENT_LIST_DIR}/libusb")
set(LIBUSB_SRC "${LIBUSB_ROOT}/libusb")

if(NOT EXISTS "${LIBUSB_SRC}/libusb.h")
  message(FATAL_ERROR "[third_party] libusb sources not found. Searched: ${LIBUSB_SRC}/libusb.h")
endif()

set(_GMUSB_LIBUSB_SRCS "")
set(_GMUSB_LIBUSB_CFG "")
if(WIN32)
  set(_GMUSB_LIBUSB_CFG "${LIBUSB_ROOT}/config/windows")
  set(_GMUSB_LIBUSB_SRCS
    core.c descriptor.c hotplug.c io.c strerror.c sync.c
    os/events_windows.c os/threads_windows.c os/windows_common.c os/windows_usbdk.c
    os/windows_winusb.c)
elseif(APPLE)
  if(NOT ((CMAKE_OSX_SYSROOT MATCHES "iphone") OR (CMAKE_OSX_SYSROOT MATCHES "appletv")))
    set(_GMUSB_LIBUSB_CFG "${LIBUSB_ROOT}/config/macos")
    set(_GMUSB_LIBUSB_SRCS
      core.c descriptor.c hotplug.c io.c strerror.c sync.c
      os/events_posix.c os/threads_posix.c os/darwin_usb.c)
  endif()
elseif(ANDROID)
  # nothing: Android is the Java extension
elseif(UNIX)
  set(_GMUSB_LIBUSB_CFG "${LIBUSB_ROOT}/config/linux")
  set(_GMUSB_LIBUSB_SRCS
    core.c descriptor.c hotplug.c io.c strerror.c sync.c
    os/events_posix.c os/threads_posix.c os/linux_usbfs.c os/linux_netlink.c)
endif()

target_include_directories(ext_third_party SYSTEM INTERFACE "${LIBUSB_SRC}")   # its pedantic warnings are not ours

if(_GMUSB_LIBUSB_SRCS)
  list(TRANSFORM _GMUSB_LIBUSB_SRCS PREPEND "${LIBUSB_SRC}/")
  if(WIN32)
    list(APPEND _GMUSB_LIBUSB_SRCS "${LIBUSB_SRC}/libusb-1.0.def" "${LIBUSB_SRC}/libusb-1.0.rc")
  endif()

  add_library(gmusb_libusb SHARED ${_GMUSB_LIBUSB_SRCS})
  set_target_properties(gmusb_libusb PROPERTIES
    PREFIX ""
    OUTPUT_NAME "libusb-1.0"
    C_STANDARD 11
    POSITION_INDEPENDENT_CODE ON)
  target_include_directories(gmusb_libusb PRIVATE "${_GMUSB_LIBUSB_CFG}" "${LIBUSB_SRC}" "${LIBUSB_SRC}/os")

  if(MSVC)
    target_compile_definitions(gmusb_libusb PRIVATE _CRT_SECURE_NO_WARNINGS _CRT_NONSTDC_NO_DEPRECATE)
    target_compile_options(gmusb_libusb PRIVATE /W1)   # third-party code: keep its warnings out of our /W4 build
  else()
    target_compile_options(gmusb_libusb PRIVATE -w)
  endif()

  if(APPLE)
    # @rpath: GMUSB's dylib has @loader_path in its rpath, so the copy beside it is the one loaded
    set_target_properties(gmusb_libusb PROPERTIES
      INSTALL_NAME_DIR "@rpath"
      BUILD_WITH_INSTALL_NAME_DIR ON
      MACOSX_RPATH ON)
    target_link_libraries(gmusb_libusb PRIVATE "-framework IOKit" "-framework CoreFoundation" "-framework Security"
                                               objc)
  elseif(UNIX)
    find_package(Threads REQUIRED)
    target_link_libraries(gmusb_libusb PRIVATE Threads::Threads)
  endif()

  target_link_libraries(ext_third_party INTERFACE gmusb_libusb)
  target_compile_definitions(ext_third_party INTERFACE GMUSB_HAS_LIBUSB=1
                             "GMUSB_LIBUSB_VERSION=\"${LIBUSB_VERSION}\"")
  # copied beside GMUSB's library by the post-build step (cmake/<platform>/extgen_post_build.cmake)
  set(EXT_TP_RUNTIME_DLLS "$<TARGET_FILE:gmusb_libusb>" PARENT_SCOPE)
else()
  set(EXT_TP_RUNTIME_DLLS "" PARENT_SCOPE)
endif()
