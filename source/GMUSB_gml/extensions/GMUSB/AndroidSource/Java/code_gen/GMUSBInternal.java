// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};

import java.nio.ByteBuffer;
import java.util.*;
import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.records.*;
import ${YYAndroidPackageName}.codecs.*;
import ${YYAndroidPackageName}.enums.*;

public abstract class GMUSBInternal extends RunnerSocial implements GMUSBInterface {

    private final GMExtWire.DispatchQueue __dispatch_queue = new GMExtWire.DispatchQueue();
    public double __EXT_NATIVE__GMUSB_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __dispatch_queue.fetch(__ret_buffer);
    }

    private final Deque<ByteBuffer> __buffer_queue = new ArrayDeque<>();
    public double __EXT_NATIVE__GMUSB_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        __buffer_queue.offer(__arg_buffer);
        return 0;
    }

    public String __EXT_NATIVE__usb_get_version()
    {
        String __result = usb_get_version();
        return __result;
    }

    public String __EXT_NATIVE__usb_last_error()
    {
        String __result = usb_last_error();
        return __result;
    }

    public double __EXT_NATIVE__usb_is_supported()
    {
        boolean __result = usb_is_supported();
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__usb_shutdown()
    {
        usb_shutdown();
        return 0;
    }

    public double __EXT_NATIVE__usb_get_open_count()
    {
        int __result = usb_get_open_count();
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_get_pending_count()
    {
        int __result = usb_get_pending_count();
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_set_log_level(double level)
    {
        int __result = usb_set_log_level((int)level);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_enumerate(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: vendor_id, type: Int32
        int vendor_id = GMExtWire.readI32(__arg_buffer);

        // field: product_id, type: Int32
        int product_id = GMExtWire.readI32(__arg_buffer);

        // field: with_strings, type: Bool
        boolean with_strings = GMExtWire.readBool(__arg_buffer);

        java.util.List<UsbDeviceInfo> __result = usb_enumerate(vendor_id, product_id, with_strings);

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: struct UsbDeviceInfo[]
        GMExtWire.writeList(__ret_buffer_writer, __result, (bb, x) -> UsbDeviceInfoCodec.write(bb, x));

        return 0;
    }

    public double __EXT_NATIVE__usb_watch(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        // field: interval_ms, type: Int32
        int interval_ms = GMExtWire.readI32(__arg_buffer);

        int __result = usb_watch(callback, interval_ms);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_unwatch()
    {
        int __result = usb_unwatch();
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_request_access(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: vendor_id, type: Int32
        int vendor_id = GMExtWire.readI32(__arg_buffer);

        // field: product_id, type: Int32
        int product_id = GMExtWire.readI32(__arg_buffer);

        // field: class_code, type: Int32
        int class_code = GMExtWire.readI32(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = usb_request_access(vendor_id, product_id, class_code, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_has_access(String path)
    {
        boolean __result = usb_has_access(path);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__usb_open(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: vendor_id, type: Int32
        int vendor_id = GMExtWire.readI32(__arg_buffer);

        // field: product_id, type: Int32
        int product_id = GMExtWire.readI32(__arg_buffer);

        // field: serial_number, type: String
        String serial_number = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = usb_open(vendor_id, product_id, serial_number, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_open_path(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: path, type: String
        String path = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = usb_open_path(path, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_close(double handle)
    {
        int __result = usb_close((int)handle);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_is_open(double handle)
    {
        boolean __result = usb_is_open((int)handle);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__usb_get_device_info(double handle, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        java.util.Optional<UsbDeviceInfo> __result = usb_get_device_info((int)handle);

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: optional<struct UsbDeviceInfo>
        GMExtWire.writeBool(__ret_buffer_writer, __result != null && __result.isPresent());
        if (__result != null && __result.isPresent())
        {
            UsbDeviceInfoCodec.write(__ret_buffer_writer, __result.get());
        }

        return 0;
    }

    public String __EXT_NATIVE__usb_get_string_descriptor(double handle, double index)
    {
        String __result = usb_get_string_descriptor((int)handle, (int)index);
        return __result;
    }

    public double __EXT_NATIVE__usb_get_configuration(double handle)
    {
        int __result = usb_get_configuration((int)handle);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_set_configuration(double handle, double value)
    {
        int __result = usb_set_configuration((int)handle, (int)value);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_claim_interface(double handle, double interface_number)
    {
        int __result = usb_claim_interface((int)handle, (int)interface_number);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_release_interface(double handle, double interface_number)
    {
        int __result = usb_release_interface((int)handle, (int)interface_number);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_set_interface_alt_setting(double handle, double interface_number, double alternate_setting)
    {
        int __result = usb_set_interface_alt_setting((int)handle, (int)interface_number, (int)alternate_setting);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_kernel_driver_active(double handle, double interface_number)
    {
        boolean __result = usb_kernel_driver_active((int)handle, (int)interface_number);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__usb_detach_kernel_driver(double handle, double interface_number)
    {
        int __result = usb_detach_kernel_driver((int)handle, (int)interface_number);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_attach_kernel_driver(double handle, double interface_number)
    {
        int __result = usb_attach_kernel_driver((int)handle, (int)interface_number);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_set_auto_detach_kernel_driver(double handle, double enable)
    {
        int __result = usb_set_auto_detach_kernel_driver((int)handle, enable != 0);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_control_transfer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: request_type, type: Int32
        int request_type = GMExtWire.readI32(__arg_buffer);

        // field: request, type: Int32
        int request = GMExtWire.readI32(__arg_buffer);

        // field: value, type: Int32
        int value = GMExtWire.readI32(__arg_buffer);

        // field: index, type: Int32
        int index = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: length, type: Int32
        int length = GMExtWire.readI32(__arg_buffer);

        // field: timeout_ms, type: Int32
        int timeout_ms = GMExtWire.readI32(__arg_buffer);

        int __result = usb_control_transfer(handle, request_type, request, value, index, buffer, offset, length, timeout_ms);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_bulk_transfer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: endpoint, type: Int32
        int endpoint = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: length, type: Int32
        int length = GMExtWire.readI32(__arg_buffer);

        // field: timeout_ms, type: Int32
        int timeout_ms = GMExtWire.readI32(__arg_buffer);

        int __result = usb_bulk_transfer(handle, endpoint, buffer, offset, length, timeout_ms);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_interrupt_transfer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: endpoint, type: Int32
        int endpoint = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: length, type: Int32
        int length = GMExtWire.readI32(__arg_buffer);

        // field: timeout_ms, type: Int32
        int timeout_ms = GMExtWire.readI32(__arg_buffer);

        int __result = usb_interrupt_transfer(handle, endpoint, buffer, offset, length, timeout_ms);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_get_last_transferred(double handle)
    {
        int __result = usb_get_last_transferred((int)handle);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_control_transfer_async(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: request_type, type: Int32
        int request_type = GMExtWire.readI32(__arg_buffer);

        // field: request, type: Int32
        int request = GMExtWire.readI32(__arg_buffer);

        // field: value, type: Int32
        int value = GMExtWire.readI32(__arg_buffer);

        // field: index, type: Int32
        int index = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: length, type: Int32
        int length = GMExtWire.readI32(__arg_buffer);

        // field: timeout_ms, type: Int32
        int timeout_ms = GMExtWire.readI32(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = usb_control_transfer_async(handle, request_type, request, value, index, buffer, offset, length, timeout_ms, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_bulk_transfer_async(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: endpoint, type: Int32
        int endpoint = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: length, type: Int32
        int length = GMExtWire.readI32(__arg_buffer);

        // field: timeout_ms, type: Int32
        int timeout_ms = GMExtWire.readI32(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = usb_bulk_transfer_async(handle, endpoint, buffer, offset, length, timeout_ms, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_interrupt_transfer_async(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: endpoint, type: Int32
        int endpoint = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: length, type: Int32
        int length = GMExtWire.readI32(__arg_buffer);

        // field: timeout_ms, type: Int32
        int timeout_ms = GMExtWire.readI32(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = usb_interrupt_transfer_async(handle, endpoint, buffer, offset, length, timeout_ms, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_cancel_transfer(double transfer_id)
    {
        int __result = usb_cancel_transfer((int)transfer_id);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_clear_halt(double handle, double endpoint)
    {
        int __result = usb_clear_halt((int)handle, (int)endpoint);
        return (double)__result;
    }

    public double __EXT_NATIVE__usb_reset_device(double handle)
    {
        int __result = usb_reset_device((int)handle);
        return (double)__result;
    }

}