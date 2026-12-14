// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.records;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.codecs.*;

import java.nio.ByteBuffer;
import java.util.List;

public record UsbConfigurationInfo(int value, String name, int attributes, int max_power_ma, java.util.List<UsbInterfaceInfo> interfaces) implements GMExtWire.ITypedStruct
{
    public static final int CODEC_ID = 3;
    @Override
    public void encode(GMExtWire.IByteWriter b)
    {
        UsbConfigurationInfoCodec.write(b, this);
    }
}
