// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.records;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.codecs.*;

import java.nio.ByteBuffer;
import java.util.List;

public record UsbInterfaceInfo(int number, int alternate_setting, int class_code, int subclass_code, int protocol_code, String name, java.util.List<UsbEndpointInfo> endpoints) implements GMExtWire.ITypedStruct
{
    public static final int CODEC_ID = 2;
    @Override
    public void encode(GMExtWire.IByteWriter b)
    {
        UsbInterfaceInfoCodec.write(b, this);
    }
}
