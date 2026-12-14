/**
 * @function_partial usb_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial usb_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial usb_is_supported
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial usb_shutdown
 * @function_end
 */

/**
 * @function_partial usb_get_open_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_get_pending_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_set_log_level
 * @param {Real} level
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_enumerate
 * @param {Real} vendor_id
 * @param {Real} product_id
 * @param {Bool} with_strings
 * @returns {Array[Struct.UsbDeviceInfo]}
 * @function_end
 */

/**
 * @function_partial usb_watch
 * @param {Function} callback
 * @param {Real} interval_ms
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_unwatch
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_request_access
 * @param {Real} vendor_id
 * @param {Real} product_id
 * @param {Real} class_code
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_has_access
 * @param {String} path
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial usb_open
 * @param {Real} vendor_id
 * @param {Real} product_id
 * @param {String} serial_number
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_open_path
 * @param {String} path
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_close
 * @param {Real} handle
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_is_open
 * @param {Real} handle
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial usb_get_device_info
 * @param {Real} handle
 * @returns {Struct.UsbDeviceInfo}
 * @function_end
 */

/**
 * @function_partial usb_get_string_descriptor
 * @param {Real} handle
 * @param {Real} index
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial usb_get_configuration
 * @param {Real} handle
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_set_configuration
 * @param {Real} handle
 * @param {Real} value
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_claim_interface
 * @param {Real} handle
 * @param {Real} interface_number
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_release_interface
 * @param {Real} handle
 * @param {Real} interface_number
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_set_interface_alt_setting
 * @param {Real} handle
 * @param {Real} interface_number
 * @param {Real} alternate_setting
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_kernel_driver_active
 * @param {Real} handle
 * @param {Real} interface_number
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial usb_detach_kernel_driver
 * @param {Real} handle
 * @param {Real} interface_number
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_attach_kernel_driver
 * @param {Real} handle
 * @param {Real} interface_number
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_set_auto_detach_kernel_driver
 * @param {Real} handle
 * @param {Bool} enable
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_control_transfer
 * @param {Real} handle
 * @param {Real} request_type
 * @param {Real} request
 * @param {Real} value
 * @param {Real} index
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} length
 * @param {Real} timeout_ms
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_bulk_transfer
 * @param {Real} handle
 * @param {Real} endpoint
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} length
 * @param {Real} timeout_ms
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_interrupt_transfer
 * @param {Real} handle
 * @param {Real} endpoint
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} length
 * @param {Real} timeout_ms
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_get_last_transferred
 * @param {Real} handle
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_control_transfer_async
 * @param {Real} handle
 * @param {Real} request_type
 * @param {Real} request
 * @param {Real} value
 * @param {Real} index
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} length
 * @param {Real} timeout_ms
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_bulk_transfer_async
 * @param {Real} handle
 * @param {Real} endpoint
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} length
 * @param {Real} timeout_ms
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_interrupt_transfer_async
 * @param {Real} handle
 * @param {Real} endpoint
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} length
 * @param {Real} timeout_ms
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_cancel_transfer
 * @param {Real} transfer_id
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_clear_halt
 * @param {Real} handle
 * @param {Real} endpoint
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial usb_reset_device
 * @param {Real} handle
 * @returns {Real}
 * @function_end
 */

/**
 * @struct_partial UsbEndpointInfo
 * @member {Real} address
 * @member {Real} number
 * @member {Bool} is_in
 * @member {Enum.UsbTransferType} transfer_type
 * @member {Real} max_packet_size
 * @member {Real} interval
 * @struct_end
 */

/**
 * @struct_partial UsbTransferResult
 * @member {Real} transfer_id
 * @member {Real} handle
 * @member {Enum.UsbTransferType} transfer_type
 * @member {Real} endpoint
 * @member {Real} error
 * @member {String} message
 * @member {Real} length
 * @member {Real} offset
 * @member {Real} requested
 * @struct_end
 */

/**
 * @struct_partial UsbInterfaceInfo
 * @member {Real} number
 * @member {Real} alternate_setting
 * @member {Real} class_code
 * @member {Real} subclass_code
 * @member {Real} protocol_code
 * @member {String} name
 * @member {Array[Struct.UsbEndpointInfo]} endpoints
 * @struct_end
 */

/**
 * @struct_partial UsbConfigurationInfo
 * @member {Real} value
 * @member {String} name
 * @member {Real} attributes
 * @member {Real} max_power_ma
 * @member {Array[Struct.UsbInterfaceInfo]} interfaces
 * @struct_end
 */

/**
 * @struct_partial UsbDeviceInfo
 * @member {String} path
 * @member {Real} vendor_id
 * @member {Real} product_id
 * @member {Real} class_code
 * @member {Real} subclass_code
 * @member {Real} protocol_code
 * @member {Real} usb_version
 * @member {Real} release_number
 * @member {String} manufacturer
 * @member {String} product
 * @member {String} serial_number
 * @member {Real} bus_number
 * @member {Real} address
 * @member {Enum.UsbSpeed} bus_speed
 * @member {Real} max_packet_size0
 * @member {Real} active_configuration
 * @member {Array[Struct.UsbConfigurationInfo]} configurations
 * @member {Bool} has_access
 * @struct_end
 */

/**
 * @struct_partial UsbEvent
 * @member {Enum.UsbEventType} type
 * @member {Real} handle
 * @member {Real} error
 * @member {String} message
 * @member {Struct.UsbDeviceInfo} [device]
 * @struct_end
 */

/**
 * @struct_partial UsbAccessResult
 * @member {Bool} success
 * @member {Real} error
 * @member {String} message
 * @member {Array[Struct.UsbDeviceInfo]} devices
 * @struct_end
 */

/**
 * @enum_partial UsbError
 * @member Ok
 * @member InvalidHandle
 * @member InvalidArgument
 * @member NotFound
 * @member AccessDenied
 * @member OpenFailed
 * @member IoFailed
 * @member Disconnected
 * @member Unsupported
 * @member Busy
 * @member Timeout
 * @member Stall
 * @member Overflow
 * @member Cancelled
 * @member NotReady
 * @member NoDriver
 * @member NoActivity
 * @enum_end
 */

/**
 * @enum_partial UsbEventType
 * @member Opened
 * @member Closed
 * @member Error
 * @member DeviceAdded
 * @member DeviceRemoved
 * @enum_end
 */

/**
 * @enum_partial UsbTransferType
 * @member Control
 * @member Isochronous
 * @member Bulk
 * @member Interrupt
 * @enum_end
 */

/**
 * @enum_partial UsbSpeed
 * @member Unknown
 * @member Low
 * @member Full
 * @member High
 * @member Super
 * @member SuperPlus
 * @enum_end
 */

/**
 * @enum_partial UsbDirection
 * @member Out
 * @member In
 * @enum_end
 */

/**
 * @enum_partial UsbRequestKind
 * @member Standard
 * @member Class
 * @member Vendor
 * @enum_end
 */

/**
 * @enum_partial UsbRecipient
 * @member Device
 * @member Interface
 * @member Endpoint
 * @member Other
 * @enum_end
 */

/**
 * @enum_partial UsbRequest
 * @member GetStatus
 * @member ClearFeature
 * @member SetFeature
 * @member SetAddress
 * @member GetDescriptor
 * @member SetDescriptor
 * @member GetConfiguration
 * @member SetConfiguration
 * @member GetInterface
 * @member SetInterface
 * @member SynchFrame
 * @enum_end
 */

/**
 * @enum_partial UsbDescriptorType
 * @member Device
 * @member Configuration
 * @member StringDescriptor
 * @member Interface
 * @member Endpoint
 * @member DeviceQualifier
 * @member Bos
 * @member Hid
 * @member Report
 * @enum_end
 */

