/// Device tree page: every USB device with its configurations, interfaces and endpoints; hot-plug; access; open
refresh = 0;
scroll = 0;
selected = "";          // path of the selected device
expanded = {};          // path -> true: the device's tree is shown
rows = [];              // the rows drawn this frame (built in Step)

// Hot-plug: the list refreshes itself and the log shows what came and went
var _r = usb_watch(function(_e)
{
    var _d = _e.device;
    if (_e.type == UsbEventType.DeviceAdded) usb_demo_log("+ " + usb_demo_device_label(_d) + "  at " + _d.path);
    else if (_e.type == UsbEventType.DeviceRemoved) usb_demo_log("- " + usb_demo_device_label(_d) + "  at " + _d.path);
    global.usb_refresh = true;
}, 500);
watching = (_r == UsbError.Ok);

/// The rows of the tree: one per device, and when expanded its configurations / interfaces / endpoints
build_rows = function()
{
    rows = [];
    var _list = global.usb_devices;
    for (var _i = 0; _i < array_length(_list); _i++)
    {
        var _d = _list[_i];
        var _open = variable_struct_exists(expanded, _d.path);
        array_push(rows, { kind: 0, depth: 0, device: _d, text: (_open ? "- " : "+ ") + usb_demo_device_label(_d)
            + "   [" + usb_demo_class_name(_d.class_code) + ", USB " + usb_demo_bcd(_d.usb_version) + ", "
            + usb_demo_speed_name(_d.bus_speed) + "]" + (_d.has_access ? "" : "  (no access)") });
        if (!_open) continue;
        array_push(rows, { kind: 1, depth: 1, device: _d, text: "path " + _d.path + "   bus " + string(_d.bus_number)
            + " address " + string(_d.address) + "   release " + usb_demo_bcd(_d.release_number) + "   EP0 "
            + string(_d.max_packet_size0) + " B   serial \"" + _d.serial_number + "\"" });
        for (var _c = 0; _c < array_length(_d.configurations); _c++)
        {
            var _cfg = _d.configurations[_c];
            array_push(rows, { kind: 1, depth: 1, device: _d, text: "configuration " + string(_cfg.value)
                + (_cfg.value == _d.active_configuration ? " (active)" : "") + (_cfg.name != "" ? " \"" + _cfg.name + "\"" : "")
                + "   " + string(_cfg.max_power_ma) + " mA" + ((_cfg.attributes & 0x40) ? ", self-powered" : "")
                + ((_cfg.attributes & 0x20) ? ", remote wakeup" : "") });
            for (var _k = 0; _k < array_length(_cfg.interfaces); _k++)
            {
                var _itf = _cfg.interfaces[_k];
                array_push(rows, { kind: 1, depth: 2, device: _d, text: "interface " + string(_itf.number) + " alt "
                    + string(_itf.alternate_setting) + "   " + usb_demo_class_name(_itf.class_code) + " (0x"
                    + usb_demo_hex(_itf.class_code, 2) + "/0x" + usb_demo_hex(_itf.subclass_code, 2) + "/0x"
                    + usb_demo_hex(_itf.protocol_code, 2) + ")" + (_itf.name != "" ? "  \"" + _itf.name + "\"" : "") });
                for (var _e = 0; _e < array_length(_itf.endpoints); _e++)
                {
                    var _ep = _itf.endpoints[_e];
                    array_push(rows, { kind: 1, depth: 3, device: _d, text: "endpoint 0x" + usb_demo_hex(_ep.address, 2)
                        + (_ep.is_in ? " IN " : " OUT ") + usb_demo_type_name(_ep.transfer_type) + "   "
                        + string(_ep.max_packet_size) + " B" + (_ep.transfer_type == UsbTransferType.Interrupt
                        || _ep.transfer_type == UsbTransferType.Isochronous ? ", interval " + string(_ep.interval) : "") });
                }
            }
        }
    }
};
