// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.List;
import ${YYAndroidPackageName}.records.*;

public final class UsbConfigurationInfoCodec {
    private UsbConfigurationInfoCodec()
    {
    }
    public static UsbConfigurationInfo read(ByteBuffer b)
    {
        int value = GMExtWire.readI32(b);

        String name = GMExtWire.readString(b);

        int attributes = GMExtWire.readI32(b);

        int max_power_ma = GMExtWire.readI32(b);

        java.util.List<UsbInterfaceInfo> interfaces = GMExtWire.readList(b, bb -> UsbInterfaceInfoCodec.read(bb));

        return new UsbConfigurationInfo(value, name, attributes, max_power_ma, interfaces);
    }

    public static void write(GMExtWire.IByteWriter b, UsbConfigurationInfo obj)
    {
        GMExtWire.writeI32(b, obj.value());

        GMExtWire.writeString(b, obj.name());

        GMExtWire.writeI32(b, obj.attributes());

        GMExtWire.writeI32(b, obj.max_power_ma());

        GMExtWire.writeList(b, obj.interfaces(), (bb, x) -> UsbInterfaceInfoCodec.write(bb, x));

    }
}