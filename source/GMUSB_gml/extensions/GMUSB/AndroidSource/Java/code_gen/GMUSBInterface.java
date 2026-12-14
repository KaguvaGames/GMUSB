// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

import java.util.Optional;
import java.util.List;

public interface GMUSBInterface {
    public String usb_get_version();
    public String usb_last_error();
    public boolean usb_is_supported();
    public void usb_shutdown();
    public int usb_get_open_count();
    public int usb_get_pending_count();
    public int usb_set_log_level(int level);
    public java.util.List<UsbDeviceInfo> usb_enumerate(int vendor_id, int product_id, boolean with_strings);
    public int usb_watch(GMFunction callback, int interval_ms);
    public int usb_unwatch();
    public int usb_request_access(int vendor_id, int product_id, int class_code, GMFunction callback);
    public boolean usb_has_access(String path);
    public int usb_open(int vendor_id, int product_id, String serial_number, GMFunction callback);
    public int usb_open_path(String path, GMFunction callback);
    public int usb_close(int handle);
    public boolean usb_is_open(int handle);
    public java.util.Optional<UsbDeviceInfo> usb_get_device_info(int handle);
    public String usb_get_string_descriptor(int handle, int index);
    public int usb_get_configuration(int handle);
    public int usb_set_configuration(int handle, int value);
    public int usb_claim_interface(int handle, int interface_number);
    public int usb_release_interface(int handle, int interface_number);
    public int usb_set_interface_alt_setting(int handle, int interface_number, int alternate_setting);
    public boolean usb_kernel_driver_active(int handle, int interface_number);
    public int usb_detach_kernel_driver(int handle, int interface_number);
    public int usb_attach_kernel_driver(int handle, int interface_number);
    public int usb_set_auto_detach_kernel_driver(int handle, boolean enable);
    public int usb_control_transfer(int handle, int request_type, int request, int value, int index, java.nio.ByteBuffer buffer, int offset, int length, int timeout_ms);
    public int usb_bulk_transfer(int handle, int endpoint, java.nio.ByteBuffer buffer, int offset, int length, int timeout_ms);
    public int usb_interrupt_transfer(int handle, int endpoint, java.nio.ByteBuffer buffer, int offset, int length, int timeout_ms);
    public int usb_get_last_transferred(int handle);
    public int usb_control_transfer_async(int handle, int request_type, int request, int value, int index, java.nio.ByteBuffer buffer, int offset, int length, int timeout_ms, GMFunction callback);
    public int usb_bulk_transfer_async(int handle, int endpoint, java.nio.ByteBuffer buffer, int offset, int length, int timeout_ms, GMFunction callback);
    public int usb_interrupt_transfer_async(int handle, int endpoint, java.nio.ByteBuffer buffer, int offset, int length, int timeout_ms, GMFunction callback);
    public int usb_cancel_transfer(int transfer_id);
    public int usb_clear_halt(int handle, int endpoint);
    public int usb_reset_device(int handle);
}