// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class UsbError : std::int32_t
    {
        Ok = 0,
        InvalidHandle = -1,
        InvalidArgument = -2,
        NotFound = -3,
        AccessDenied = -4,
        OpenFailed = -5,
        IoFailed = -6,
        Disconnected = -7,
        Unsupported = -8,
        Busy = -9,
        Timeout = -10,
        Stall = -11,
        Overflow = -12,
        Cancelled = -13,
        NotReady = -14,
        NoDriver = -15,
        NoActivity = -100
    };

    enum class UsbEventType : std::int32_t
    {
        Opened = 0,
        Closed = 1,
        Error = 2,
        DeviceAdded = 3,
        DeviceRemoved = 4
    };

    enum class UsbTransferType : std::int32_t
    {
        Control = 0,
        Isochronous = 1,
        Bulk = 2,
        Interrupt = 3
    };

    enum class UsbSpeed : std::int32_t
    {
        Unknown = 0,
        Low = 1,
        Full = 2,
        High = 3,
        Super = 4,
        SuperPlus = 5
    };

    enum class UsbDirection : std::int32_t
    {
        Out = 0,
        In = 128
    };

    enum class UsbRequestKind : std::int32_t
    {
        Standard = 0,
        Class = 32,
        Vendor = 64
    };

    enum class UsbRecipient : std::int32_t
    {
        Device = 0,
        Interface = 1,
        Endpoint = 2,
        Other = 3
    };

    enum class UsbRequest : std::int32_t
    {
        GetStatus = 0,
        ClearFeature = 1,
        SetFeature = 3,
        SetAddress = 5,
        GetDescriptor = 6,
        SetDescriptor = 7,
        GetConfiguration = 8,
        SetConfiguration = 9,
        GetInterface = 10,
        SetInterface = 11,
        SynchFrame = 12
    };

    enum class UsbDescriptorType : std::int32_t
    {
        Device = 1,
        Configuration = 2,
        StringDescriptor = 3,
        Interface = 4,
        Endpoint = 5,
        DeviceQualifier = 6,
        Bos = 15,
        Hid = 33,
        Report = 34
    };

}


namespace gm_structs
{
    struct UsbEndpointInfo;
    struct UsbTransferResult;
    struct UsbInterfaceInfo;
    struct UsbConfigurationInfo;
    struct UsbDeviceInfo;
    struct UsbEvent;
    struct UsbAccessResult;

    struct UsbEndpointInfo
    {
        std::int32_t address;
        std::int32_t number;
        bool is_in;
        gm_enums::UsbTransferType transfer_type;
        std::int32_t max_packet_size;
        std::int32_t interval;
    };

    struct UsbTransferResult
    {
        std::int32_t transfer_id;
        std::int32_t handle;
        gm_enums::UsbTransferType transfer_type;
        std::int32_t endpoint;
        std::int32_t error;
        std::string message;
        std::int32_t length;
        std::int32_t offset;
        std::int32_t requested;
    };

    struct UsbInterfaceInfo
    {
        std::int32_t number;
        std::int32_t alternate_setting;
        std::int32_t class_code;
        std::int32_t subclass_code;
        std::int32_t protocol_code;
        std::string name;
        std::vector<gm_structs::UsbEndpointInfo> endpoints;
    };

    struct UsbConfigurationInfo
    {
        std::int32_t value;
        std::string name;
        std::int32_t attributes;
        std::int32_t max_power_ma;
        std::vector<gm_structs::UsbInterfaceInfo> interfaces;
    };

    struct UsbDeviceInfo
    {
        std::string path;
        std::int32_t vendor_id;
        std::int32_t product_id;
        std::int32_t class_code;
        std::int32_t subclass_code;
        std::int32_t protocol_code;
        std::int32_t usb_version;
        std::int32_t release_number;
        std::string manufacturer;
        std::string product;
        std::string serial_number;
        std::int32_t bus_number;
        std::int32_t address;
        gm_enums::UsbSpeed bus_speed;
        std::int32_t max_packet_size0;
        std::int32_t active_configuration;
        std::vector<gm_structs::UsbConfigurationInfo> configurations;
        bool has_access;
    };

    struct UsbEvent
    {
        gm_enums::UsbEventType type;
        std::int32_t handle;
        std::int32_t error;
        std::string message;
        std::optional<gm_structs::UsbDeviceInfo> device;
    };

    struct UsbAccessResult
    {
        bool success;
        std::int32_t error;
        std::string message;
        std::vector<gm_structs::UsbDeviceInfo> devices;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::UsbEndpointInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::UsbEndpointInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.address);
        gm::wire::codec::writeValue(_buf, obj.number);
        gm::wire::codec::writeValue(_buf, obj.is_in);
        gm::wire::codec::writeValue(_buf, obj.transfer_type);
        gm::wire::codec::writeValue(_buf, obj.max_packet_size);
        gm::wire::codec::writeValue(_buf, obj.interval);
    }

    template<>
    inline gm_structs::UsbEndpointInfo readValue<gm_structs::UsbEndpointInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::UsbEndpointInfo obj;
        obj.address = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.number = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.is_in = gm::wire::codec::readValue<bool>(_buf);
        obj.transfer_type = gm::wire::codec::readValue<gm_enums::UsbTransferType>(_buf);
        obj.max_packet_size = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.interval = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::UsbTransferResult>(gm::byteio::IByteWriter& _buf, const gm_structs::UsbTransferResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.transfer_id);
        gm::wire::codec::writeValue(_buf, obj.handle);
        gm::wire::codec::writeValue(_buf, obj.transfer_type);
        gm::wire::codec::writeValue(_buf, obj.endpoint);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.length);
        gm::wire::codec::writeValue(_buf, obj.offset);
        gm::wire::codec::writeValue(_buf, obj.requested);
    }

    template<>
    inline gm_structs::UsbTransferResult readValue<gm_structs::UsbTransferResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::UsbTransferResult obj;
        obj.transfer_id = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.handle = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.transfer_type = gm::wire::codec::readValue<gm_enums::UsbTransferType>(_buf);
        obj.endpoint = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.length = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.offset = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.requested = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::UsbInterfaceInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::UsbInterfaceInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.number);
        gm::wire::codec::writeValue(_buf, obj.alternate_setting);
        gm::wire::codec::writeValue(_buf, obj.class_code);
        gm::wire::codec::writeValue(_buf, obj.subclass_code);
        gm::wire::codec::writeValue(_buf, obj.protocol_code);
        gm::wire::codec::writeValue(_buf, obj.name);
        gm::wire::codec::writeValue(_buf, obj.endpoints);
    }

    template<>
    inline gm_structs::UsbInterfaceInfo readValue<gm_structs::UsbInterfaceInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::UsbInterfaceInfo obj;
        obj.number = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.alternate_setting = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.class_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.subclass_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.protocol_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.name = gm::wire::codec::readValue<std::string>(_buf);
        obj.endpoints = gm::wire::codec::readVector<gm_structs::UsbEndpointInfo>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::UsbConfigurationInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::UsbConfigurationInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.value);
        gm::wire::codec::writeValue(_buf, obj.name);
        gm::wire::codec::writeValue(_buf, obj.attributes);
        gm::wire::codec::writeValue(_buf, obj.max_power_ma);
        gm::wire::codec::writeValue(_buf, obj.interfaces);
    }

    template<>
    inline gm_structs::UsbConfigurationInfo readValue<gm_structs::UsbConfigurationInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::UsbConfigurationInfo obj;
        obj.value = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.name = gm::wire::codec::readValue<std::string>(_buf);
        obj.attributes = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.max_power_ma = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.interfaces = gm::wire::codec::readVector<gm_structs::UsbInterfaceInfo>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::UsbDeviceInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::UsbDeviceInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.path);
        gm::wire::codec::writeValue(_buf, obj.vendor_id);
        gm::wire::codec::writeValue(_buf, obj.product_id);
        gm::wire::codec::writeValue(_buf, obj.class_code);
        gm::wire::codec::writeValue(_buf, obj.subclass_code);
        gm::wire::codec::writeValue(_buf, obj.protocol_code);
        gm::wire::codec::writeValue(_buf, obj.usb_version);
        gm::wire::codec::writeValue(_buf, obj.release_number);
        gm::wire::codec::writeValue(_buf, obj.manufacturer);
        gm::wire::codec::writeValue(_buf, obj.product);
        gm::wire::codec::writeValue(_buf, obj.serial_number);
        gm::wire::codec::writeValue(_buf, obj.bus_number);
        gm::wire::codec::writeValue(_buf, obj.address);
        gm::wire::codec::writeValue(_buf, obj.bus_speed);
        gm::wire::codec::writeValue(_buf, obj.max_packet_size0);
        gm::wire::codec::writeValue(_buf, obj.active_configuration);
        gm::wire::codec::writeValue(_buf, obj.configurations);
        gm::wire::codec::writeValue(_buf, obj.has_access);
    }

    template<>
    inline gm_structs::UsbDeviceInfo readValue<gm_structs::UsbDeviceInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::UsbDeviceInfo obj;
        obj.path = gm::wire::codec::readValue<std::string>(_buf);
        obj.vendor_id = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.product_id = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.class_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.subclass_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.protocol_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.usb_version = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.release_number = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.manufacturer = gm::wire::codec::readValue<std::string>(_buf);
        obj.product = gm::wire::codec::readValue<std::string>(_buf);
        obj.serial_number = gm::wire::codec::readValue<std::string>(_buf);
        obj.bus_number = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.address = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.bus_speed = gm::wire::codec::readValue<gm_enums::UsbSpeed>(_buf);
        obj.max_packet_size0 = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.active_configuration = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.configurations = gm::wire::codec::readVector<gm_structs::UsbConfigurationInfo>(_buf);
        obj.has_access = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::UsbEvent>(gm::byteio::IByteWriter& _buf, const gm_structs::UsbEvent& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.handle);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.device);
    }

    template<>
    inline gm_structs::UsbEvent readValue<gm_structs::UsbEvent>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::UsbEvent obj;
        obj.type = gm::wire::codec::readValue<gm_enums::UsbEventType>(_buf);
        obj.handle = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.device = gm::wire::codec::readOptional<gm_structs::UsbDeviceInfo>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::UsbAccessResult>(gm::byteio::IByteWriter& _buf, const gm_structs::UsbAccessResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.devices);
    }

    template<>
    inline gm_structs::UsbAccessResult readValue<gm_structs::UsbAccessResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::UsbAccessResult obj;
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.devices = gm::wire::codec::readVector<gm_structs::UsbDeviceInfo>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::UsbEndpointInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::UsbTransferResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::UsbInterfaceInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

    template<>
    struct gm_struct_traits<gm_structs::UsbConfigurationInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 3;
    };

    template<>
    struct gm_struct_traits<gm_structs::UsbDeviceInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 4;
    };

    template<>
    struct gm_struct_traits<gm_structs::UsbEvent>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 5;
    };

    template<>
    struct gm_struct_traits<gm_structs::UsbAccessResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 6;
    };

}

std::string usb_get_version();
std::string usb_last_error();
bool usb_is_supported();
void usb_shutdown();
std::int32_t usb_get_open_count();
std::int32_t usb_get_pending_count();
std::int32_t usb_set_log_level(std::int32_t level);
std::vector<gm_structs::UsbDeviceInfo> usb_enumerate(std::int32_t vendor_id, std::int32_t product_id, bool with_strings);
std::int32_t usb_watch(const gm::wire::GMFunction& callback, std::int32_t interval_ms);
std::int32_t usb_unwatch();
std::int32_t usb_request_access(std::int32_t vendor_id, std::int32_t product_id, std::int32_t class_code, const gm::wire::GMFunction& callback);
bool usb_has_access(std::string_view path);
std::int32_t usb_open(std::int32_t vendor_id, std::int32_t product_id, std::string_view serial_number, const gm::wire::GMFunction& callback);
std::int32_t usb_open_path(std::string_view path, const gm::wire::GMFunction& callback);
std::int32_t usb_close(std::int32_t handle);
bool usb_is_open(std::int32_t handle);
std::optional<gm_structs::UsbDeviceInfo> usb_get_device_info(std::int32_t handle);
std::string usb_get_string_descriptor(std::int32_t handle, std::int32_t index);
std::int32_t usb_get_configuration(std::int32_t handle);
std::int32_t usb_set_configuration(std::int32_t handle, std::int32_t value);
std::int32_t usb_claim_interface(std::int32_t handle, std::int32_t interface_number);
std::int32_t usb_release_interface(std::int32_t handle, std::int32_t interface_number);
std::int32_t usb_set_interface_alt_setting(std::int32_t handle, std::int32_t interface_number, std::int32_t alternate_setting);
bool usb_kernel_driver_active(std::int32_t handle, std::int32_t interface_number);
std::int32_t usb_detach_kernel_driver(std::int32_t handle, std::int32_t interface_number);
std::int32_t usb_attach_kernel_driver(std::int32_t handle, std::int32_t interface_number);
std::int32_t usb_set_auto_detach_kernel_driver(std::int32_t handle, bool enable);
std::int32_t usb_control_transfer(std::int32_t handle, std::int32_t request_type, std::int32_t request, std::int32_t value, std::int32_t index, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms);
std::int32_t usb_bulk_transfer(std::int32_t handle, std::int32_t endpoint, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms);
std::int32_t usb_interrupt_transfer(std::int32_t handle, std::int32_t endpoint, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms);
std::int32_t usb_get_last_transferred(std::int32_t handle);
std::int32_t usb_control_transfer_async(std::int32_t handle, std::int32_t request_type, std::int32_t request, std::int32_t value, std::int32_t index, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms, const gm::wire::GMFunction& callback);
std::int32_t usb_bulk_transfer_async(std::int32_t handle, std::int32_t endpoint, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms, const gm::wire::GMFunction& callback);
std::int32_t usb_interrupt_transfer_async(std::int32_t handle, std::int32_t endpoint, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t length, std::int32_t timeout_ms, const gm::wire::GMFunction& callback);
std::int32_t usb_cancel_transfer(std::int32_t transfer_id);
std::int32_t usb_clear_halt(std::int32_t handle, std::int32_t endpoint);
std::int32_t usb_reset_device(std::int32_t handle);
