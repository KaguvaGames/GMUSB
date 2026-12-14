{
  "$GMExtension": "",
  "%Name": "GMUSB",
  "androidactivityinject": null,
  "androidclassname": "GMUSB",
  "androidcodeinjection": "",
  "androidinject": null,
  "androidmanifestinject": null,
  "androidPermissions": [],
  "androidProps": true,
  "androidsourcedir": "",
  "author": "",
  "classname": "GMUSB",
  "copyToTargets": -1,
  "description": "Raw USB device access (libusb, Android USB host, WebUSB): enumerate, hot-plug, claim interfaces, control / bulk / interrupt transfers, sync and async",
  "exportToGame": true,
  "extensionVersion": "1.0.0",
  "files": [
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": -1,
      "filename": "GMUSB.ext",
      "final": "usb_shutdown",
      "functions": [
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_get_version",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__usb_get_version",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_get_version",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_last_error",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__usb_last_error",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_last_error",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_is_supported",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_is_supported",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_is_supported",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_shutdown",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_shutdown",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_shutdown",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_get_open_count",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_get_open_count",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_get_open_count",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_get_pending_count",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_get_pending_count",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_get_pending_count",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_set_log_level",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} level\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_set_log_level",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_set_log_level",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_enumerate",
          "argCount": 4,
          "args": [
            1,
            2,
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_enumerate",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_enumerate",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_watch",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_watch",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_watch",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_unwatch",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_unwatch",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_unwatch",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_request_access",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_request_access",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_request_access",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_has_access",
          "argCount": 1,
          "args": [
            1
          ],
          "documentation": "@param {String} path\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_has_access",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_has_access",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_open",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_open",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_open",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_open_path",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_open_path",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_open_path",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_close",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} handle\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_close",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_close",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_is_open",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} handle\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_is_open",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_is_open",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_get_device_info",
          "argCount": 3,
          "args": [
            2,
            1,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_get_device_info",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_get_device_info",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_get_string_descriptor",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} index\n@returns {String}",
          "externalName": "__EXT_NATIVE__usb_get_string_descriptor",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_get_string_descriptor",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_get_configuration",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} handle\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_get_configuration",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_get_configuration",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_set_configuration",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} value\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_set_configuration",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_set_configuration",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_claim_interface",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} interface_number\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_claim_interface",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_claim_interface",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_release_interface",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} interface_number\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_release_interface",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_release_interface",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_set_interface_alt_setting",
          "argCount": 3,
          "args": [
            2,
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} interface_number\n@param {Real} alternate_setting\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_set_interface_alt_setting",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_set_interface_alt_setting",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_kernel_driver_active",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} interface_number\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_kernel_driver_active",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_kernel_driver_active",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_detach_kernel_driver",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} interface_number\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_detach_kernel_driver",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_detach_kernel_driver",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_attach_kernel_driver",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} interface_number\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_attach_kernel_driver",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_attach_kernel_driver",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_set_auto_detach_kernel_driver",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} enable\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_set_auto_detach_kernel_driver",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_set_auto_detach_kernel_driver",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_control_transfer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_control_transfer",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_control_transfer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_bulk_transfer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_bulk_transfer",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_bulk_transfer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_interrupt_transfer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_interrupt_transfer",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_interrupt_transfer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_get_last_transferred",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} handle\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_get_last_transferred",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_get_last_transferred",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_control_transfer_async",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_control_transfer_async",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_control_transfer_async",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_bulk_transfer_async",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_bulk_transfer_async",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_bulk_transfer_async",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__usb_interrupt_transfer_async",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_interrupt_transfer_async",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__usb_interrupt_transfer_async",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_cancel_transfer",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} transfer_id\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_cancel_transfer",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_cancel_transfer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_clear_halt",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} handle\n@param {Real} endpoint\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_clear_halt",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_clear_halt",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "usb_reset_device",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} handle\n@returns {Real}",
          "externalName": "__EXT_NATIVE__usb_reset_device",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "usb_reset_device",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMUSB_invocation_handler",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMUSB_invocation_handler",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__GMUSB_invocation_handler",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMUSB_queue_buffer",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMUSB_queue_buffer",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__GMUSB_queue_buffer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        }
      ],
      "init": "",
      "kind": 4,
      "name": "",
      "origname": "",
      "ProxyFiles": [
        {
          "$GMProxyFile": "",
          "%Name": "GMUSB.dll",
          "name": "GMUSB.dll",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 6
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMUSB.dylib",
          "name": "libGMUSB.dylib",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 1
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMUSB.so",
          "name": "libGMUSB.so",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 7
        },
        {
          "$GMProxyFile": "",
          "%Name": "GMUSB.js",
          "name": "GMUSB.js",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 5
        }
      ],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    },
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": 64,
      "filename": "libusb-1.0.dll",
      "final": "",
      "functions": [],
      "init": "",
      "kind": 1,
      "name": "",
      "origname": "",
      "ProxyFiles": [],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    },
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": 2,
      "filename": "libusb-1.0.dylib",
      "final": "",
      "functions": [],
      "init": "",
      "kind": 1,
      "name": "",
      "origname": "",
      "ProxyFiles": [],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    },
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": 128,
      "filename": "libusb-1.0.so",
      "final": "",
      "functions": [],
      "init": "",
      "kind": 1,
      "name": "",
      "origname": "",
      "ProxyFiles": [],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    }
  ],
  "gradleinject": null,
  "hasConvertedCodeInjection": true,
  "helpfile": "",
  "HTML5CodeInjection": "",
  "html5Props": true,
  "IncludedResources": [],
  "installdir": "",
  "iosCocoaPodDependencies": "",
  "iosCocoaPods": "",
  "ioscodeinjection": "",
  "iosdelegatename": "",
  "iosplistinject": "",
  "iosProps": false,
  "iosSystemFrameworkEntries": [],
  "iosThirdPartyFrameworkEntries": [],
  "license": "MIT",
  "maccompilerflags": "",
  "maclinkerflags": "-ObjC",
  "macsourcedir": "",
  "name": "GMUSB",
  "options": [],
  "optionsFile": "options.json",
  "packageId": "",
  "parent": {
    "name": "GMUSB",
    "path": "folders/GMUSB.yy"
  },
  "productId": "",
  "resourceType": "GMExtension",
  "resourceVersion": "2.0",
  "sourcedir": "",
  "supportedTargets": -1,
  "tvosclassname": null,
  "tvosCocoaPodDependencies": "",
  "tvosCocoaPods": "",
  "tvoscodeinjection": "",
  "tvosdelegatename": null,
  "tvosmaccompilerflags": "",
  "tvosmaclinkerflags": "",
  "tvosplistinject": null,
  "tvosProps": false,
  "tvosSystemFrameworkEntries": [],
  "tvosThirdPartyFrameworkEntries": []
}