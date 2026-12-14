// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.List;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class UsbDeviceInfoCodec {
    private UsbDeviceInfoCodec()
    {
    }
    public static UsbDeviceInfo read(ByteBuffer b)
    {
        String path = GMExtWire.readString(b);

        int vendor_id = GMExtWire.readI32(b);

        int product_id = GMExtWire.readI32(b);

        int class_code = GMExtWire.readI32(b);

        int subclass_code = GMExtWire.readI32(b);

        int protocol_code = GMExtWire.readI32(b);

        int usb_version = GMExtWire.readI32(b);

        int release_number = GMExtWire.readI32(b);

        String manufacturer = GMExtWire.readString(b);

        String product = GMExtWire.readString(b);

        String serial_number = GMExtWire.readString(b);

        int bus_number = GMExtWire.readI32(b);

        int address = GMExtWire.readI32(b);

        UsbSpeed bus_speed = UsbSpeed.from(GMExtWire.readI32(b));

        int max_packet_size0 = GMExtWire.readI32(b);

        int active_configuration = GMExtWire.readI32(b);

        java.util.List<UsbConfigurationInfo> configurations = GMExtWire.readList(b, bb -> UsbConfigurationInfoCodec.read(bb));

        boolean has_access = GMExtWire.readBool(b);

        return new UsbDeviceInfo(path, vendor_id, product_id, class_code, subclass_code, protocol_code, usb_version, release_number, manufacturer, product, serial_number, bus_number, address, bus_speed, max_packet_size0, active_configuration, configurations, has_access);
    }

    public static void write(GMExtWire.IByteWriter b, UsbDeviceInfo obj)
    {
        GMExtWire.writeString(b, obj.path());

        GMExtWire.writeI32(b, obj.vendor_id());

        GMExtWire.writeI32(b, obj.product_id());

        GMExtWire.writeI32(b, obj.class_code());

        GMExtWire.writeI32(b, obj.subclass_code());

        GMExtWire.writeI32(b, obj.protocol_code());

        GMExtWire.writeI32(b, obj.usb_version());

        GMExtWire.writeI32(b, obj.release_number());

        GMExtWire.writeString(b, obj.manufacturer());

        GMExtWire.writeString(b, obj.product());

        GMExtWire.writeString(b, obj.serial_number());

        GMExtWire.writeI32(b, obj.bus_number());

        GMExtWire.writeI32(b, obj.address());

        GMExtWire.writeI32(b, obj.bus_speed().value());

        GMExtWire.writeI32(b, obj.max_packet_size0());

        GMExtWire.writeI32(b, obj.active_configuration());

        GMExtWire.writeList(b, obj.configurations(), (bb, x) -> UsbConfigurationInfoCodec.write(bb, x));

        GMExtWire.writeBool(b, obj.has_access());

    }
}