// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMUSB_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMUSB_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE__usb_get_version();
GMEXPORT char* __EXT_NATIVE__usb_last_error();
GMEXPORT double __EXT_NATIVE__usb_is_supported();
GMEXPORT double __EXT_NATIVE__usb_shutdown();
GMEXPORT double __EXT_NATIVE__usb_get_open_count();
GMEXPORT double __EXT_NATIVE__usb_get_pending_count();
GMEXPORT double __EXT_NATIVE__usb_set_log_level(double level);
GMEXPORT double __EXT_NATIVE__usb_enumerate(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_watch(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_unwatch();
GMEXPORT double __EXT_NATIVE__usb_request_access(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_has_access(char* path);
GMEXPORT double __EXT_NATIVE__usb_open(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_open_path(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_close(double handle);
GMEXPORT double __EXT_NATIVE__usb_is_open(double handle);
GMEXPORT double __EXT_NATIVE__usb_get_device_info(double handle, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT char* __EXT_NATIVE__usb_get_string_descriptor(double handle, double index);
GMEXPORT double __EXT_NATIVE__usb_get_configuration(double handle);
GMEXPORT double __EXT_NATIVE__usb_set_configuration(double handle, double value);
GMEXPORT double __EXT_NATIVE__usb_claim_interface(double handle, double interface_number);
GMEXPORT double __EXT_NATIVE__usb_release_interface(double handle, double interface_number);
GMEXPORT double __EXT_NATIVE__usb_set_interface_alt_setting(double handle, double interface_number, double alternate_setting);
GMEXPORT double __EXT_NATIVE__usb_kernel_driver_active(double handle, double interface_number);
GMEXPORT double __EXT_NATIVE__usb_detach_kernel_driver(double handle, double interface_number);
GMEXPORT double __EXT_NATIVE__usb_attach_kernel_driver(double handle, double interface_number);
GMEXPORT double __EXT_NATIVE__usb_set_auto_detach_kernel_driver(double handle, double enable);
GMEXPORT double __EXT_NATIVE__usb_control_transfer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_bulk_transfer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_interrupt_transfer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_get_last_transferred(double handle);
GMEXPORT double __EXT_NATIVE__usb_control_transfer_async(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_bulk_transfer_async(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_interrupt_transfer_async(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__usb_cancel_transfer(double transfer_id);
GMEXPORT double __EXT_NATIVE__usb_clear_halt(double handle, double endpoint);
GMEXPORT double __EXT_NATIVE__usb_reset_device(double handle);

