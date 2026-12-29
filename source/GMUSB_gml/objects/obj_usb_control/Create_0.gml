/// Control-transfer page: standard requests on endpoint 0 of the open device (descriptors, strings, status) and a
/// request editor. Works on every platform with the async calls; desktop and Android can also send synchronously.
results = [];             // lines, newest last
use_async = true;
langid = 0x0409;
pending = 0;

// The request editor
req = { dir: UsbDirection.In, kind: UsbRequestKind.Standard, recipient: UsbRecipient.Device,
        request: UsbRequest.GetDescriptor, value: (UsbDescriptorType.Device << 8), index: 0, length: 18 };

say = function(_s)
{
    array_push(results, _s);
    if (array_length(results) > 300) array_delete(results, 0, 1);
    show_debug_message("GMUSB control: " + _s);
};

/// Sends one control transfer; _done(buffer, length) runs with the answer (IN), then the buffer is freed
send = function(_label, _type, _request, _value, _index, _length, _done = undefined, _out_bytes = undefined)
{
    var _s = global.usb_session;
    if (!is_struct(_s)) { say("no device open"); return; }
    var _buf = buffer_create(max(1, _length), buffer_fixed, 1);
    if (is_array(_out_bytes)) for (var _i = 0; _i < min(_length, array_length(_out_bytes)); _i++) buffer_poke(_buf, _i, buffer_u8, _out_bytes[_i]);
    if (!use_async)
    {
        var _t0 = get_timer();
        var _n = usb_control_transfer(_s.handle, _type, _request, _value, _index, _buf, 0, _length, 1000);
        var _us = get_timer() - _t0;
        if (_n < 0) say(_label + ": " + usb_demo_error_name(_n) + " " + (usb_last_error() ?? "") + "  (sync)");
        else
        {
            say(_label + ": " + string(_n) + " bytes in " + string(round(_us / 1000)) + " ms (sync)   " + usb_demo_buffer_hex(_buf, 0, _n, 24));
            if (!is_undefined(_done)) _done(_buf, _n);
        }
        buffer_delete(_buf);
        return;
    }
    var _ctx = { page: id, label: _label, buf: _buf, done: _done, t0: get_timer() };
    var _r = usb_control_transfer_async(_s.handle, _type, _request, _value, _index, _buf, 0, _length, 2000,
        method(_ctx, function(_res)
        {
            if (instance_exists(page))
            {
                page.pending--;
                var _ms = round((get_timer() - t0) / 1000);
                if (_res.error != UsbError.Ok)
                    page.say(label + ": " + usb_demo_error_name(_res.error) + " " + _res.message + "  (async, " + string(_ms) + " ms)");
                else
                {
                    page.say(label + ": " + string(_res.length) + " bytes in " + string(_ms) + " ms (async #" + string(_res.transfer_id)
                        + ")   " + usb_demo_buffer_hex(buf, 0, _res.length, 24));
                    if (!is_undefined(done)) done(buf, _res.length);
                }
            }
            if (buffer_exists(buf)) buffer_delete(buf);
        }));
    if (_r > 0) pending++;
    else say(_label + ": could not start: " + usb_demo_error_name(_r) + " " + (usb_last_error() ?? ""));
};


read_device_descriptor = function()
{
    send("GET_DESCRIPTOR device", UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device, UsbRequest.GetDescriptor,
        UsbDescriptorType.Device << 8, 0, 18, method(self, function(_b, _n)
    {
        if (_n < 18) return;
        say("    bcdUSB " + usb_demo_bcd(buffer_peek(_b, 2, buffer_u16)) + "  class 0x" + usb_demo_hex(buffer_peek(_b, 4, buffer_u8))
            + "  EP0 " + string(buffer_peek(_b, 7, buffer_u8)) + " B  vendor 0x" + usb_demo_hex(buffer_peek(_b, 8, buffer_u16), 4)
            + "  product 0x" + usb_demo_hex(buffer_peek(_b, 10, buffer_u16), 4) + "  release " + usb_demo_bcd(buffer_peek(_b, 12, buffer_u16))
            + "  strings " + string(buffer_peek(_b, 14, buffer_u8)) + "/" + string(buffer_peek(_b, 15, buffer_u8)) + "/"
            + string(buffer_peek(_b, 16, buffer_u8)) + "  configurations " + string(buffer_peek(_b, 17, buffer_u8)));
        // the three strings it names
        var _names = ["manufacturer", "product", "serial"];
        for (var _k = 0; _k < 3; _k++)
        {
            var _idx = buffer_peek(_b, 14 + _k, buffer_u8);
            if (_idx > 0) read_string(_idx, _names[_k]);
        }
    }));
};

read_config_descriptor = function()
{
    send("GET_DESCRIPTOR configuration 0", UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device,
        UsbRequest.GetDescriptor, UsbDescriptorType.Configuration << 8, 0, 512, method(self, function(_b, _n)
    {
        // walk the descriptors it contains
        var _p = 0, _guard = 0;
        while (_p + 2 <= _n && _guard++ < 200)
        {
            var _len = buffer_peek(_b, _p, buffer_u8), _type = buffer_peek(_b, _p + 1, buffer_u8);
            if (_len < 2) break;
            var _what = "type 0x" + usb_demo_hex(_type);
            switch (_type)
            {
                case 2: _what = "configuration " + string(buffer_peek(_b, _p + 5, buffer_u8)) + ", " + string(buffer_peek(_b, _p + 4, buffer_u8)) + " interface(s)"; break;
                case 4: _what = "  interface " + string(buffer_peek(_b, _p + 2, buffer_u8)) + " alt " + string(buffer_peek(_b, _p + 3, buffer_u8)) + ", " + usb_demo_class_name(buffer_peek(_b, _p + 5, buffer_u8)); break;
                case 5: _what = "    endpoint 0x" + usb_demo_hex(buffer_peek(_b, _p + 2, buffer_u8)) + " " + usb_demo_type_name(buffer_peek(_b, _p + 3, buffer_u8) & 3) + " " + string(buffer_peek(_b, _p + 4, buffer_u16)) + " B"; break;
                case 0x0B: _what = "  interface association"; break;
                case 0x21: _what = "  HID / class descriptor"; break;
                case 0x24: _what = "  class-specific interface descriptor"; break;
                case 0x25: _what = "  class-specific endpoint descriptor"; break;
            }
            say("    " + _what + "  (" + string(_len) + " bytes)");
            _p += _len;
        }
    }));
};

read_string = function(_index, _what = "")
{
    var _page = self;      // inside { } self would be the new struct
    send("GET_DESCRIPTOR string " + string(_index) + (_what != "" ? " (" + _what + ")" : ""),
        UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device, UsbRequest.GetDescriptor,
        (UsbDescriptorType.StringDescriptor << 8) | _index, langid, 255, method({ page: _page }, function(_b, _n)
    {
        var _s = usb_demo_parse_string_descriptor(_b, 0, _n);
        page.say("    = \"" + string(_s ?? "(not a string descriptor)") + "\"");
    }));
};

read_languages = function()
{
    send("GET_DESCRIPTOR string 0 (languages)", UsbDirection.In | UsbRequestKind.Standard | UsbRecipient.Device,
        UsbRequest.GetDescriptor, UsbDescriptorType.StringDescriptor << 8, 0, 255, method(self, function(_b, _n)
    {
        var _s = "    languages:";
        for (var _i = 2; _i + 1 < _n; _i += 2) _s += " 0x" + usb_demo_hex(buffer_peek(_b, _i, buffer_u16), 4);
        if (_n >= 4) langid = buffer_peek(_b, 2, buffer_u16);
        say(_s);
    }));
};
