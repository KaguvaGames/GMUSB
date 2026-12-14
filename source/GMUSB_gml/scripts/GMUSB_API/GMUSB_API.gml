// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum UsbError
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
}

enum UsbEventType
{
    Opened = 0,
    Closed = 1,
    Error = 2,
    DeviceAdded = 3,
    DeviceRemoved = 4
}

enum UsbTransferType
{
    Control = 0,
    Isochronous = 1,
    Bulk = 2,
    Interrupt = 3
}

enum UsbSpeed
{
    Unknown = 0,
    Low = 1,
    Full = 2,
    High = 3,
    Super = 4,
    SuperPlus = 5
}

enum UsbDirection
{
    Out = 0,
    In = 128
}

enum UsbRequestKind
{
    Standard = 0,
    Class = 32,
    Vendor = 64
}

enum UsbRecipient
{
    Device = 0,
    Interface = 1,
    Endpoint = 2,
    Other = 3
}

enum UsbRequest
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
}

enum UsbDescriptorType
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
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.UsbEndpointInfo}
 */
function UsbEndpointInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3467019588;

    self.address = undefined;
    self.number = undefined;
    self.is_in = undefined;
    self.transfer_type = undefined;
    self.max_packet_size = undefined;
    self.interval = undefined;

}

/**
 * @returns {Struct.UsbTransferResult}
 */
function UsbTransferResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2597792075;

    self.transfer_id = undefined;
    self.handle = undefined;
    self.transfer_type = undefined;
    self.endpoint = undefined;
    self.error = undefined;
    self.message = undefined;
    self.length = undefined;
    self.offset = undefined;
    self.requested = undefined;

}

/**
 * @returns {Struct.UsbInterfaceInfo}
 */
function UsbInterfaceInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 475965136;

    self.number = undefined;
    self.alternate_setting = undefined;
    self.class_code = undefined;
    self.subclass_code = undefined;
    self.protocol_code = undefined;
    self.name = undefined;
    self.endpoints = undefined;

}

/**
 * @returns {Struct.UsbConfigurationInfo}
 */
function UsbConfigurationInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3280738701;

    self.value = undefined;
    self.name = undefined;
    self.attributes = undefined;
    self.max_power_ma = undefined;
    self.interfaces = undefined;

}

/**
 * @returns {Struct.UsbDeviceInfo}
 */
function UsbDeviceInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2941564091;

    self.path = undefined;
    self.vendor_id = undefined;
    self.product_id = undefined;
    self.class_code = undefined;
    self.subclass_code = undefined;
    self.protocol_code = undefined;
    self.usb_version = undefined;
    self.release_number = undefined;
    self.manufacturer = undefined;
    self.product = undefined;
    self.serial_number = undefined;
    self.bus_number = undefined;
    self.address = undefined;
    self.bus_speed = undefined;
    self.max_packet_size0 = undefined;
    self.active_configuration = undefined;
    self.configurations = undefined;
    self.has_access = undefined;

}

/**
 * @returns {Struct.UsbEvent}
 */
function UsbEvent() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 189548347;

    self.type = undefined;
    self.handle = undefined;
    self.error = undefined;
    self.message = undefined;
    self.device = undefined;

}

/**
 * @returns {Struct.UsbAccessResult}
 */
function UsbAccessResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2562088374;

    self.success = undefined;
    self.error = undefined;
    self.message = undefined;
    self.devices = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __UsbEndpointInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.UsbEndpointInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __UsbEndpointInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: address, type: Int32
        if (!is_numeric(self.address)) show_error($"{_where} :: self.address expected number", true);
        buffer_write(_buffer, buffer_s32, self.address);

        // field: number, type: Int32
        if (!is_numeric(self.number)) show_error($"{_where} :: self.number expected number", true);
        buffer_write(_buffer, buffer_s32, self.number);

        // field: is_in, type: Bool
        if (!is_bool(self.is_in)) show_error($"{_where} :: self.is_in expected bool", true);
        buffer_write(_buffer, buffer_bool, self.is_in);

        // field: transfer_type, type: enum UsbTransferType

        if (!is_numeric(self.transfer_type)) show_error($"{_where} :: self.transfer_type expected number", true);
        buffer_write(_buffer, buffer_s32, self.transfer_type);

        // field: max_packet_size, type: Int32
        if (!is_numeric(self.max_packet_size)) show_error($"{_where} :: self.max_packet_size expected number", true);
        buffer_write(_buffer, buffer_s32, self.max_packet_size);

        // field: interval, type: Int32
        if (!is_numeric(self.interval)) show_error($"{_where} :: self.interval expected number", true);
        buffer_write(_buffer, buffer_s32, self.interval);

    }
}

/**
 * @func __UsbEndpointInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.UsbEndpointInfo}
 * @ignore
 */
function __UsbEndpointInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new UsbEndpointInfo();
    with (_inst)
    {
        // field: address, type: Int32
        self.address = buffer_read(_buffer, buffer_s32);

        // field: number, type: Int32
        self.number = buffer_read(_buffer, buffer_s32);

        // field: is_in, type: Bool
        self.is_in = bool(buffer_read(_buffer, buffer_bool));

        // field: transfer_type, type: enum UsbTransferType
        self.transfer_type = buffer_read(_buffer, buffer_s32);

        // field: max_packet_size, type: Int32
        self.max_packet_size = buffer_read(_buffer, buffer_s32);

        // field: interval, type: Int32
        self.interval = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __UsbTransferResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.UsbTransferResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __UsbTransferResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: transfer_id, type: Int32
        if (!is_numeric(self.transfer_id)) show_error($"{_where} :: self.transfer_id expected number", true);
        buffer_write(_buffer, buffer_s32, self.transfer_id);

        // field: handle, type: Int32
        if (!is_numeric(self.handle)) show_error($"{_where} :: self.handle expected number", true);
        buffer_write(_buffer, buffer_s32, self.handle);

        // field: transfer_type, type: enum UsbTransferType

        if (!is_numeric(self.transfer_type)) show_error($"{_where} :: self.transfer_type expected number", true);
        buffer_write(_buffer, buffer_s32, self.transfer_type);

        // field: endpoint, type: Int32
        if (!is_numeric(self.endpoint)) show_error($"{_where} :: self.endpoint expected number", true);
        buffer_write(_buffer, buffer_s32, self.endpoint);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: length, type: Int32
        if (!is_numeric(self.length)) show_error($"{_where} :: self.length expected number", true);
        buffer_write(_buffer, buffer_s32, self.length);

        // field: offset, type: Int32
        if (!is_numeric(self.offset)) show_error($"{_where} :: self.offset expected number", true);
        buffer_write(_buffer, buffer_s32, self.offset);

        // field: requested, type: Int32
        if (!is_numeric(self.requested)) show_error($"{_where} :: self.requested expected number", true);
        buffer_write(_buffer, buffer_s32, self.requested);

    }
}

/**
 * @func __UsbTransferResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.UsbTransferResult}
 * @ignore
 */
function __UsbTransferResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new UsbTransferResult();
    with (_inst)
    {
        // field: transfer_id, type: Int32
        self.transfer_id = buffer_read(_buffer, buffer_s32);

        // field: handle, type: Int32
        self.handle = buffer_read(_buffer, buffer_s32);

        // field: transfer_type, type: enum UsbTransferType
        self.transfer_type = buffer_read(_buffer, buffer_s32);

        // field: endpoint, type: Int32
        self.endpoint = buffer_read(_buffer, buffer_s32);

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: length, type: Int32
        self.length = buffer_read(_buffer, buffer_s32);

        // field: offset, type: Int32
        self.offset = buffer_read(_buffer, buffer_s32);

        // field: requested, type: Int32
        self.requested = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __UsbInterfaceInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.UsbInterfaceInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __UsbInterfaceInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: number, type: Int32
        if (!is_numeric(self.number)) show_error($"{_where} :: self.number expected number", true);
        buffer_write(_buffer, buffer_s32, self.number);

        // field: alternate_setting, type: Int32
        if (!is_numeric(self.alternate_setting)) show_error($"{_where} :: self.alternate_setting expected number", true);
        buffer_write(_buffer, buffer_s32, self.alternate_setting);

        // field: class_code, type: Int32
        if (!is_numeric(self.class_code)) show_error($"{_where} :: self.class_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.class_code);

        // field: subclass_code, type: Int32
        if (!is_numeric(self.subclass_code)) show_error($"{_where} :: self.subclass_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.subclass_code);

        // field: protocol_code, type: Int32
        if (!is_numeric(self.protocol_code)) show_error($"{_where} :: self.protocol_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.protocol_code);

        // field: name, type: String
        if (!is_string(self.name)) show_error($"{_where} :: self.name expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.name));
        buffer_write(_buffer, buffer_string, self.name);

        // field: endpoints, type: struct UsbEndpointInfo[]
        if (!is_array(self.endpoints)) show_error($"{_where} :: self.endpoints expected array", true);
        var __length__ = array_length(self.endpoints);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (self.endpoints[_i].__uid != 3467019588) show_error($"{_where} :: self.endpoints[_i] expected UsbEndpointInfo", true);
            __UsbEndpointInfo_encode(self.endpoints[_i], _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __UsbInterfaceInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.UsbInterfaceInfo}
 * @ignore
 */
function __UsbInterfaceInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new UsbInterfaceInfo();
    with (_inst)
    {
        // field: number, type: Int32
        self.number = buffer_read(_buffer, buffer_s32);

        // field: alternate_setting, type: Int32
        self.alternate_setting = buffer_read(_buffer, buffer_s32);

        // field: class_code, type: Int32
        self.class_code = buffer_read(_buffer, buffer_s32);

        // field: subclass_code, type: Int32
        self.subclass_code = buffer_read(_buffer, buffer_s32);

        // field: protocol_code, type: Int32
        self.protocol_code = buffer_read(_buffer, buffer_s32);

        // field: name, type: String
        buffer_read(_buffer, buffer_u32);
        self.name = buffer_read(_buffer, buffer_string);

        // field: endpoints, type: struct UsbEndpointInfo[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.endpoints = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.endpoints[_i] = __UsbEndpointInfo_decode(_buffer, buffer_tell(_buffer));
        }

    }

    return _inst;
}

/**
 * @func __UsbConfigurationInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.UsbConfigurationInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __UsbConfigurationInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: value, type: Int32
        if (!is_numeric(self.value)) show_error($"{_where} :: self.value expected number", true);
        buffer_write(_buffer, buffer_s32, self.value);

        // field: name, type: String
        if (!is_string(self.name)) show_error($"{_where} :: self.name expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.name));
        buffer_write(_buffer, buffer_string, self.name);

        // field: attributes, type: Int32
        if (!is_numeric(self.attributes)) show_error($"{_where} :: self.attributes expected number", true);
        buffer_write(_buffer, buffer_s32, self.attributes);

        // field: max_power_ma, type: Int32
        if (!is_numeric(self.max_power_ma)) show_error($"{_where} :: self.max_power_ma expected number", true);
        buffer_write(_buffer, buffer_s32, self.max_power_ma);

        // field: interfaces, type: struct UsbInterfaceInfo[]
        if (!is_array(self.interfaces)) show_error($"{_where} :: self.interfaces expected array", true);
        var __length__ = array_length(self.interfaces);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (self.interfaces[_i].__uid != 475965136) show_error($"{_where} :: self.interfaces[_i] expected UsbInterfaceInfo", true);
            __UsbInterfaceInfo_encode(self.interfaces[_i], _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __UsbConfigurationInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.UsbConfigurationInfo}
 * @ignore
 */
function __UsbConfigurationInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new UsbConfigurationInfo();
    with (_inst)
    {
        // field: value, type: Int32
        self.value = buffer_read(_buffer, buffer_s32);

        // field: name, type: String
        buffer_read(_buffer, buffer_u32);
        self.name = buffer_read(_buffer, buffer_string);

        // field: attributes, type: Int32
        self.attributes = buffer_read(_buffer, buffer_s32);

        // field: max_power_ma, type: Int32
        self.max_power_ma = buffer_read(_buffer, buffer_s32);

        // field: interfaces, type: struct UsbInterfaceInfo[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.interfaces = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.interfaces[_i] = __UsbInterfaceInfo_decode(_buffer, buffer_tell(_buffer));
        }

    }

    return _inst;
}

/**
 * @func __UsbDeviceInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.UsbDeviceInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __UsbDeviceInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: path, type: String
        if (!is_string(self.path)) show_error($"{_where} :: self.path expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.path));
        buffer_write(_buffer, buffer_string, self.path);

        // field: vendor_id, type: Int32
        if (!is_numeric(self.vendor_id)) show_error($"{_where} :: self.vendor_id expected number", true);
        buffer_write(_buffer, buffer_s32, self.vendor_id);

        // field: product_id, type: Int32
        if (!is_numeric(self.product_id)) show_error($"{_where} :: self.product_id expected number", true);
        buffer_write(_buffer, buffer_s32, self.product_id);

        // field: class_code, type: Int32
        if (!is_numeric(self.class_code)) show_error($"{_where} :: self.class_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.class_code);

        // field: subclass_code, type: Int32
        if (!is_numeric(self.subclass_code)) show_error($"{_where} :: self.subclass_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.subclass_code);

        // field: protocol_code, type: Int32
        if (!is_numeric(self.protocol_code)) show_error($"{_where} :: self.protocol_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.protocol_code);

        // field: usb_version, type: Int32
        if (!is_numeric(self.usb_version)) show_error($"{_where} :: self.usb_version expected number", true);
        buffer_write(_buffer, buffer_s32, self.usb_version);

        // field: release_number, type: Int32
        if (!is_numeric(self.release_number)) show_error($"{_where} :: self.release_number expected number", true);
        buffer_write(_buffer, buffer_s32, self.release_number);

        // field: manufacturer, type: String
        if (!is_string(self.manufacturer)) show_error($"{_where} :: self.manufacturer expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.manufacturer));
        buffer_write(_buffer, buffer_string, self.manufacturer);

        // field: product, type: String
        if (!is_string(self.product)) show_error($"{_where} :: self.product expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.product));
        buffer_write(_buffer, buffer_string, self.product);

        // field: serial_number, type: String
        if (!is_string(self.serial_number)) show_error($"{_where} :: self.serial_number expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.serial_number));
        buffer_write(_buffer, buffer_string, self.serial_number);

        // field: bus_number, type: Int32
        if (!is_numeric(self.bus_number)) show_error($"{_where} :: self.bus_number expected number", true);
        buffer_write(_buffer, buffer_s32, self.bus_number);

        // field: address, type: Int32
        if (!is_numeric(self.address)) show_error($"{_where} :: self.address expected number", true);
        buffer_write(_buffer, buffer_s32, self.address);

        // field: bus_speed, type: enum UsbSpeed

        if (!is_numeric(self.bus_speed)) show_error($"{_where} :: self.bus_speed expected number", true);
        buffer_write(_buffer, buffer_s32, self.bus_speed);

        // field: max_packet_size0, type: Int32
        if (!is_numeric(self.max_packet_size0)) show_error($"{_where} :: self.max_packet_size0 expected number", true);
        buffer_write(_buffer, buffer_s32, self.max_packet_size0);

        // field: active_configuration, type: Int32
        if (!is_numeric(self.active_configuration)) show_error($"{_where} :: self.active_configuration expected number", true);
        buffer_write(_buffer, buffer_s32, self.active_configuration);

        // field: configurations, type: struct UsbConfigurationInfo[]
        if (!is_array(self.configurations)) show_error($"{_where} :: self.configurations expected array", true);
        var __length__ = array_length(self.configurations);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (self.configurations[_i].__uid != 3280738701) show_error($"{_where} :: self.configurations[_i] expected UsbConfigurationInfo", true);
            __UsbConfigurationInfo_encode(self.configurations[_i], _buffer, buffer_tell(_buffer), _where);
        }

        // field: has_access, type: Bool
        if (!is_bool(self.has_access)) show_error($"{_where} :: self.has_access expected bool", true);
        buffer_write(_buffer, buffer_bool, self.has_access);

    }
}

/**
 * @func __UsbDeviceInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.UsbDeviceInfo}
 * @ignore
 */
function __UsbDeviceInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new UsbDeviceInfo();
    with (_inst)
    {
        // field: path, type: String
        buffer_read(_buffer, buffer_u32);
        self.path = buffer_read(_buffer, buffer_string);

        // field: vendor_id, type: Int32
        self.vendor_id = buffer_read(_buffer, buffer_s32);

        // field: product_id, type: Int32
        self.product_id = buffer_read(_buffer, buffer_s32);

        // field: class_code, type: Int32
        self.class_code = buffer_read(_buffer, buffer_s32);

        // field: subclass_code, type: Int32
        self.subclass_code = buffer_read(_buffer, buffer_s32);

        // field: protocol_code, type: Int32
        self.protocol_code = buffer_read(_buffer, buffer_s32);

        // field: usb_version, type: Int32
        self.usb_version = buffer_read(_buffer, buffer_s32);

        // field: release_number, type: Int32
        self.release_number = buffer_read(_buffer, buffer_s32);

        // field: manufacturer, type: String
        buffer_read(_buffer, buffer_u32);
        self.manufacturer = buffer_read(_buffer, buffer_string);

        // field: product, type: String
        buffer_read(_buffer, buffer_u32);
        self.product = buffer_read(_buffer, buffer_string);

        // field: serial_number, type: String
        buffer_read(_buffer, buffer_u32);
        self.serial_number = buffer_read(_buffer, buffer_string);

        // field: bus_number, type: Int32
        self.bus_number = buffer_read(_buffer, buffer_s32);

        // field: address, type: Int32
        self.address = buffer_read(_buffer, buffer_s32);

        // field: bus_speed, type: enum UsbSpeed
        self.bus_speed = buffer_read(_buffer, buffer_s32);

        // field: max_packet_size0, type: Int32
        self.max_packet_size0 = buffer_read(_buffer, buffer_s32);

        // field: active_configuration, type: Int32
        self.active_configuration = buffer_read(_buffer, buffer_s32);

        // field: configurations, type: struct UsbConfigurationInfo[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.configurations = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.configurations[_i] = __UsbConfigurationInfo_decode(_buffer, buffer_tell(_buffer));
        }

        // field: has_access, type: Bool
        self.has_access = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

/**
 * @func __UsbEvent_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.UsbEvent} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __UsbEvent_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: enum UsbEventType

        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: handle, type: Int32
        if (!is_numeric(self.handle)) show_error($"{_where} :: self.handle expected number", true);
        buffer_write(_buffer, buffer_s32, self.handle);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: device, type: optional<struct UsbDeviceInfo>
        if (is_undefined(self.device))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (self.device.__uid != 2941564091) show_error($"{_where} :: self.device expected UsbDeviceInfo", true);
            __UsbDeviceInfo_encode(self.device, _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __UsbEvent_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.UsbEvent}
 * @ignore
 */
function __UsbEvent_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new UsbEvent();
    with (_inst)
    {
        // field: type, type: enum UsbEventType
        self.type = buffer_read(_buffer, buffer_s32);

        // field: handle, type: Int32
        self.handle = buffer_read(_buffer, buffer_s32);

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: device, type: optional<struct UsbDeviceInfo>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.device = __UsbDeviceInfo_decode(_buffer, buffer_tell(_buffer));
        }
        else
        {
            self.device = undefined;
        }

    }

    return _inst;
}

/**
 * @func __UsbAccessResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.UsbAccessResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __UsbAccessResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: devices, type: struct UsbDeviceInfo[]
        if (!is_array(self.devices)) show_error($"{_where} :: self.devices expected array", true);
        var __length__ = array_length(self.devices);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (self.devices[_i].__uid != 2941564091) show_error($"{_where} :: self.devices[_i] expected UsbDeviceInfo", true);
            __UsbDeviceInfo_encode(self.devices[_i], _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __UsbAccessResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.UsbAccessResult}
 * @ignore
 */
function __UsbAccessResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new UsbAccessResult();
    with (_inst)
    {
        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: devices, type: struct UsbDeviceInfo[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.devices = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.devices[_i] = __UsbDeviceInfo_decode(_buffer, buffer_tell(_buffer));
        }

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function usb_get_version (no wrapper is required)


// Skipping function usb_last_error (no wrapper is required)


// Skipping function usb_is_supported (no wrapper is required)


// Skipping function usb_shutdown (no wrapper is required)


// Skipping function usb_get_open_count (no wrapper is required)


// Skipping function usb_get_pending_count (no wrapper is required)


// Skipping function usb_set_log_level (no wrapper is required)


/**
 * @param {Real} _vendor_id
 * @param {Real} _product_id
 * @param {Bool} _with_strings
 * @returns {Array[Struct.UsbDeviceInfo]}
 */
function usb_enumerate(_vendor_id, _product_id, _with_strings)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _vendor_id, type: Int32
    if (!is_numeric(_vendor_id)) show_error($"{_GMFUNCTION_} :: _vendor_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _vendor_id);

    // param: _product_id, type: Int32
    if (!is_numeric(_product_id)) show_error($"{_GMFUNCTION_} :: _product_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _product_id);

    // param: _with_strings, type: Bool
    if (!is_bool(_with_strings)) show_error($"{_GMFUNCTION_} :: _with_strings expected bool", true);
    buffer_write(__args_buffer__, buffer_bool, _with_strings);

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __usb_enumerate(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = __UsbDeviceInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    }
    return __result__;
}

/**
 * @param {Function} _callback
 * @param {Real} _interval_ms
 * @returns {Real}
 */
function usb_watch(_callback, _interval_ms)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUSB_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    // param: _interval_ms, type: Int32
    if (!is_numeric(_interval_ms)) show_error($"{_GMFUNCTION_} :: _interval_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _interval_ms);

    var __return_value__ = __usb_watch(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function usb_unwatch (no wrapper is required)


/**
 * @param {Real} _vendor_id
 * @param {Real} _product_id
 * @param {Real} _class_code
 * @param {Function} _callback
 * @returns {Real}
 */
function usb_request_access(_vendor_id, _product_id, _class_code, _callback)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUSB_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _vendor_id, type: Int32
    if (!is_numeric(_vendor_id)) show_error($"{_GMFUNCTION_} :: _vendor_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _vendor_id);

    // param: _product_id, type: Int32
    if (!is_numeric(_product_id)) show_error($"{_GMFUNCTION_} :: _product_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _product_id);

    // param: _class_code, type: Int32
    if (!is_numeric(_class_code)) show_error($"{_GMFUNCTION_} :: _class_code expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _class_code);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __usb_request_access(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function usb_has_access (no wrapper is required)


/**
 * @param {Real} _vendor_id
 * @param {Real} _product_id
 * @param {String} _serial_number
 * @param {Function} _callback
 * @returns {Real}
 */
function usb_open(_vendor_id, _product_id, _serial_number, _callback)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUSB_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _vendor_id, type: Int32
    if (!is_numeric(_vendor_id)) show_error($"{_GMFUNCTION_} :: _vendor_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _vendor_id);

    // param: _product_id, type: Int32
    if (!is_numeric(_product_id)) show_error($"{_GMFUNCTION_} :: _product_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _product_id);

    // param: _serial_number, type: String
    if (!is_string(_serial_number)) show_error($"{_GMFUNCTION_} :: _serial_number expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_serial_number));
    buffer_write(__args_buffer__, buffer_string, _serial_number);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __usb_open(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {String} _path
 * @param {Function} _callback
 * @returns {Real}
 */
function usb_open_path(_path, _callback)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUSB_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _path, type: String
    if (!is_string(_path)) show_error($"{_GMFUNCTION_} :: _path expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_path));
    buffer_write(__args_buffer__, buffer_string, _path);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __usb_open_path(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function usb_close (no wrapper is required)


// Skipping function usb_is_open (no wrapper is required)


/**
 * @param {Real} _handle
 * @returns {Struct.UsbDeviceInfo}
 */
function usb_get_device_info(_handle)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __usb_get_device_info(_handle, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    if (buffer_read(__ret_buffer__, buffer_bool))
    {
        __result__ = __UsbDeviceInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    }
    else
    {
        __result__ = undefined;
    }
    return __result__;
}

// Skipping function usb_get_string_descriptor (no wrapper is required)


// Skipping function usb_get_configuration (no wrapper is required)


// Skipping function usb_set_configuration (no wrapper is required)


// Skipping function usb_claim_interface (no wrapper is required)


// Skipping function usb_release_interface (no wrapper is required)


// Skipping function usb_set_interface_alt_setting (no wrapper is required)


// Skipping function usb_kernel_driver_active (no wrapper is required)


// Skipping function usb_detach_kernel_driver (no wrapper is required)


// Skipping function usb_attach_kernel_driver (no wrapper is required)


// Skipping function usb_set_auto_detach_kernel_driver (no wrapper is required)


/**
 * @param {Real} _handle
 * @param {Real} _request_type
 * @param {Real} _request
 * @param {Real} _value
 * @param {Real} _index
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _length
 * @param {Real} _timeout_ms
 * @returns {Real}
 */
function usb_control_transfer(_handle, _request_type, _request, _value, _index, _buffer, _offset, _length, _timeout_ms)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _request_type, type: Int32
    if (!is_numeric(_request_type)) show_error($"{_GMFUNCTION_} :: _request_type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _request_type);

    // param: _request, type: Int32
    if (!is_numeric(_request)) show_error($"{_GMFUNCTION_} :: _request expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _request);

    // param: _value, type: Int32
    if (!is_numeric(_value)) show_error($"{_GMFUNCTION_} :: _value expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _value);

    // param: _index, type: Int32
    if (!is_numeric(_index)) show_error($"{_GMFUNCTION_} :: _index expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _index);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMUSB_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _length, type: Int32
    if (!is_numeric(_length)) show_error($"{_GMFUNCTION_} :: _length expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _length);

    // param: _timeout_ms, type: Int32
    if (!is_numeric(_timeout_ms)) show_error($"{_GMFUNCTION_} :: _timeout_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _timeout_ms);

    var __return_value__ = __usb_control_transfer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Real} _endpoint
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _length
 * @param {Real} _timeout_ms
 * @returns {Real}
 */
function usb_bulk_transfer(_handle, _endpoint, _buffer, _offset, _length, _timeout_ms)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _endpoint, type: Int32
    if (!is_numeric(_endpoint)) show_error($"{_GMFUNCTION_} :: _endpoint expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _endpoint);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMUSB_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _length, type: Int32
    if (!is_numeric(_length)) show_error($"{_GMFUNCTION_} :: _length expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _length);

    // param: _timeout_ms, type: Int32
    if (!is_numeric(_timeout_ms)) show_error($"{_GMFUNCTION_} :: _timeout_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _timeout_ms);

    var __return_value__ = __usb_bulk_transfer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Real} _endpoint
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _length
 * @param {Real} _timeout_ms
 * @returns {Real}
 */
function usb_interrupt_transfer(_handle, _endpoint, _buffer, _offset, _length, _timeout_ms)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _endpoint, type: Int32
    if (!is_numeric(_endpoint)) show_error($"{_GMFUNCTION_} :: _endpoint expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _endpoint);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMUSB_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _length, type: Int32
    if (!is_numeric(_length)) show_error($"{_GMFUNCTION_} :: _length expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _length);

    // param: _timeout_ms, type: Int32
    if (!is_numeric(_timeout_ms)) show_error($"{_GMFUNCTION_} :: _timeout_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _timeout_ms);

    var __return_value__ = __usb_interrupt_transfer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function usb_get_last_transferred (no wrapper is required)


/**
 * @param {Real} _handle
 * @param {Real} _request_type
 * @param {Real} _request
 * @param {Real} _value
 * @param {Real} _index
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _length
 * @param {Real} _timeout_ms
 * @param {Function} _callback
 * @returns {Real}
 */
function usb_control_transfer_async(_handle, _request_type, _request, _value, _index, _buffer, _offset, _length, _timeout_ms, _callback)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUSB_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _request_type, type: Int32
    if (!is_numeric(_request_type)) show_error($"{_GMFUNCTION_} :: _request_type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _request_type);

    // param: _request, type: Int32
    if (!is_numeric(_request)) show_error($"{_GMFUNCTION_} :: _request expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _request);

    // param: _value, type: Int32
    if (!is_numeric(_value)) show_error($"{_GMFUNCTION_} :: _value expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _value);

    // param: _index, type: Int32
    if (!is_numeric(_index)) show_error($"{_GMFUNCTION_} :: _index expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _index);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMUSB_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _length, type: Int32
    if (!is_numeric(_length)) show_error($"{_GMFUNCTION_} :: _length expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _length);

    // param: _timeout_ms, type: Int32
    if (!is_numeric(_timeout_ms)) show_error($"{_GMFUNCTION_} :: _timeout_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _timeout_ms);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __usb_control_transfer_async(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Real} _endpoint
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _length
 * @param {Real} _timeout_ms
 * @param {Function} _callback
 * @returns {Real}
 */
function usb_bulk_transfer_async(_handle, _endpoint, _buffer, _offset, _length, _timeout_ms, _callback)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUSB_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _endpoint, type: Int32
    if (!is_numeric(_endpoint)) show_error($"{_GMFUNCTION_} :: _endpoint expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _endpoint);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMUSB_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _length, type: Int32
    if (!is_numeric(_length)) show_error($"{_GMFUNCTION_} :: _length expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _length);

    // param: _timeout_ms, type: Int32
    if (!is_numeric(_timeout_ms)) show_error($"{_GMFUNCTION_} :: _timeout_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _timeout_ms);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __usb_bulk_transfer_async(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Real} _endpoint
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _length
 * @param {Real} _timeout_ms
 * @param {Function} _callback
 * @returns {Real}
 */
function usb_interrupt_transfer_async(_handle, _endpoint, _buffer, _offset, _length, _timeout_ms, _callback)
{
    var __available__ = __GMUSB_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUSB_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _endpoint, type: Int32
    if (!is_numeric(_endpoint)) show_error($"{_GMFUNCTION_} :: _endpoint expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _endpoint);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMUSB_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _length, type: Int32
    if (!is_numeric(_length)) show_error($"{_GMFUNCTION_} :: _length expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _length);

    // param: _timeout_ms, type: Int32
    if (!is_numeric(_timeout_ms)) show_error($"{_GMFUNCTION_} :: _timeout_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _timeout_ms);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __usb_interrupt_transfer_async(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function usb_cancel_transfer (no wrapper is required)


// Skipping function usb_clear_halt (no wrapper is required)


// Skipping function usb_reset_device (no wrapper is required)


/// @ignore
function __GMUSB_get_decoders()
{
    static __decoders__ = [
        __UsbEndpointInfo_decode,
        __UsbTransferResult_decode,
        __UsbInterfaceInfo_decode,
        __UsbConfigurationInfo_decode,
        __UsbDeviceInfo_decode,
        __UsbEvent_decode,
        __UsbAccessResult_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMUSB_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMUSB_invocation_handler, __GMUSB_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMUSB_is_available()
{
    static __available__ = extension_exists("GMUSB");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export UsbError, UsbEventType, UsbTransferType, UsbSpeed, UsbDirection, UsbRequestKind, UsbRecipient, UsbRequest, UsbDescriptorType, UsbEndpointInfo, UsbTransferResult, UsbInterfaceInfo, UsbConfigurationInfo, UsbDeviceInfo, UsbEvent, UsbAccessResult, usb_enumerate, usb_watch, usb_request_access, usb_open, usb_open_path, usb_get_device_info, usb_control_transfer, usb_bulk_transfer, usb_interrupt_transfer, usb_control_transfer_async, usb_bulk_transfer_async, usb_interrupt_transfer_async
