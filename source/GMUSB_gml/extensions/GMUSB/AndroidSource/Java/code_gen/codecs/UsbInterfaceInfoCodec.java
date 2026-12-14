// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.List;
import ${YYAndroidPackageName}.records.*;

public final class UsbInterfaceInfoCodec {
    private UsbInterfaceInfoCodec()
    {
    }
    public static UsbInterfaceInfo read(ByteBuffer b)
    {
        int number = GMExtWire.readI32(b);

        int alternate_setting = GMExtWire.readI32(b);

        int class_code = GMExtWire.readI32(b);

        int subclass_code = GMExtWire.readI32(b);

        int protocol_code = GMExtWire.readI32(b);

        String name = GMExtWire.readString(b);

        java.util.List<UsbEndpointInfo> endpoints = GMExtWire.readList(b, bb -> UsbEndpointInfoCodec.read(bb));

        return new UsbInterfaceInfo(number, alternate_setting, class_code, subclass_code, protocol_code, name, endpoints);
    }

    public static void write(GMExtWire.IByteWriter b, UsbInterfaceInfo obj)
    {
        GMExtWire.writeI32(b, obj.number());

        GMExtWire.writeI32(b, obj.alternate_setting());

        GMExtWire.writeI32(b, obj.class_code());

        GMExtWire.writeI32(b, obj.subclass_code());

        GMExtWire.writeI32(b, obj.protocol_code());

        GMExtWire.writeString(b, obj.name());

        GMExtWire.writeList(b, obj.endpoints(), (bb, x) -> UsbEndpointInfoCodec.write(bb, x));

    }
}