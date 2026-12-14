// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMUSBInternal_native.h"
#include "GMUSBInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMUSB_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMUSB_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE__usb_get_version()
{
    static std::string __result;
    __result = usb_get_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__usb_last_error()
{
    static std::string __result;
    __result = usb_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__usb_is_supported()
{
    auto&& __result = usb_is_supported();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_shutdown()
{
    usb_shutdown();
    return 0;
}

GMEXPORT double __EXT_NATIVE__usb_get_open_count()
{
    auto&& __result = usb_get_open_count();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_get_pending_count()
{
    auto&& __result = usb_get_pending_count();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_set_log_level(double level)
{
    auto&& __result = usb_set_log_level(static_cast<std::int32_t>(level));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_enumerate(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: vendor_id, type: Int32
    std::int32_t vendor_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: product_id, type: Int32
    std::int32_t product_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: with_strings, type: Bool
    bool with_strings = gm::wire::codec::readValue<bool>(__br);

    auto&& __result = usb_enumerate(vendor_id, product_id, with_strings);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct UsbDeviceInfo[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__usb_watch(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    // field: interval_ms, type: Int32
    std::int32_t interval_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = usb_watch(callback, interval_ms);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_unwatch()
{
    auto&& __result = usb_unwatch();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_request_access(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: vendor_id, type: Int32
    std::int32_t vendor_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: product_id, type: Int32
    std::int32_t product_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: class_code, type: Int32
    std::int32_t class_code = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = usb_request_access(vendor_id, product_id, class_code, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_has_access(char* path)
{
    auto&& __result = usb_has_access(path);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_open(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: vendor_id, type: Int32
    std::int32_t vendor_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: product_id, type: Int32
    std::int32_t product_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: serial_number, type: String
    std::string_view serial_number = gm::wire::codec::readValue<std::string_view>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = usb_open(vendor_id, product_id, serial_number, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_open_path(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: path, type: String
    std::string_view path = gm::wire::codec::readValue<std::string_view>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = usb_open_path(path, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_close(double handle)
{
    auto&& __result = usb_close(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_is_open(double handle)
{
    auto&& __result = usb_is_open(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_get_device_info(double handle, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = usb_get_device_info(static_cast<std::int32_t>(handle));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: optional<struct UsbDeviceInfo>
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT char* __EXT_NATIVE__usb_get_string_descriptor(double handle, double index)
{
    static std::string __result;
    __result = usb_get_string_descriptor(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(index));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__usb_get_configuration(double handle)
{
    auto&& __result = usb_get_configuration(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_set_configuration(double handle, double value)
{
    auto&& __result = usb_set_configuration(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(value));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_claim_interface(double handle, double interface_number)
{
    auto&& __result = usb_claim_interface(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(interface_number));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_release_interface(double handle, double interface_number)
{
    auto&& __result = usb_release_interface(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(interface_number));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_set_interface_alt_setting(double handle, double interface_number, double alternate_setting)
{
    auto&& __result = usb_set_interface_alt_setting(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(interface_number), static_cast<std::int32_t>(alternate_setting));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_kernel_driver_active(double handle, double interface_number)
{
    auto&& __result = usb_kernel_driver_active(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(interface_number));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_detach_kernel_driver(double handle, double interface_number)
{
    auto&& __result = usb_detach_kernel_driver(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(interface_number));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_attach_kernel_driver(double handle, double interface_number)
{
    auto&& __result = usb_attach_kernel_driver(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(interface_number));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_set_auto_detach_kernel_driver(double handle, double enable)
{
    auto&& __result = usb_set_auto_detach_kernel_driver(static_cast<std::int32_t>(handle), static_cast<bool>(enable));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_control_transfer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: request_type, type: Int32
    std::int32_t request_type = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: request, type: Int32
    std::int32_t request = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: value, type: Int32
    std::int32_t value = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: index, type: Int32
    std::int32_t index = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: length, type: Int32
    std::int32_t length = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timeout_ms, type: Int32
    std::int32_t timeout_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = usb_control_transfer(handle, request_type, request, value, index, buffer, offset, length, timeout_ms);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_bulk_transfer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: endpoint, type: Int32
    std::int32_t endpoint = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: length, type: Int32
    std::int32_t length = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timeout_ms, type: Int32
    std::int32_t timeout_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = usb_bulk_transfer(handle, endpoint, buffer, offset, length, timeout_ms);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_interrupt_transfer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: endpoint, type: Int32
    std::int32_t endpoint = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: length, type: Int32
    std::int32_t length = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timeout_ms, type: Int32
    std::int32_t timeout_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = usb_interrupt_transfer(handle, endpoint, buffer, offset, length, timeout_ms);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_get_last_transferred(double handle)
{
    auto&& __result = usb_get_last_transferred(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_control_transfer_async(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: request_type, type: Int32
    std::int32_t request_type = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: request, type: Int32
    std::int32_t request = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: value, type: Int32
    std::int32_t value = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: index, type: Int32
    std::int32_t index = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: length, type: Int32
    std::int32_t length = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timeout_ms, type: Int32
    std::int32_t timeout_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = usb_control_transfer_async(handle, request_type, request, value, index, buffer, offset, length, timeout_ms, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_bulk_transfer_async(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: endpoint, type: Int32
    std::int32_t endpoint = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: length, type: Int32
    std::int32_t length = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timeout_ms, type: Int32
    std::int32_t timeout_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = usb_bulk_transfer_async(handle, endpoint, buffer, offset, length, timeout_ms, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_interrupt_transfer_async(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: endpoint, type: Int32
    std::int32_t endpoint = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: length, type: Int32
    std::int32_t length = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timeout_ms, type: Int32
    std::int32_t timeout_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = usb_interrupt_transfer_async(handle, endpoint, buffer, offset, length, timeout_ms, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_cancel_transfer(double transfer_id)
{
    auto&& __result = usb_cancel_transfer(static_cast<std::int32_t>(transfer_id));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_clear_halt(double handle, double endpoint)
{
    auto&& __result = usb_clear_halt(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(endpoint));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__usb_reset_device(double handle)
{
    auto&& __result = usb_reset_device(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

