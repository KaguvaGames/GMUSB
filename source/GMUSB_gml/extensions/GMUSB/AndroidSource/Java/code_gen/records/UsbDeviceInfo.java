// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.records;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.codecs.*;
import ${YYAndroidPackageName}.enums.*;

import java.nio.ByteBuffer;
import java.util.List;

public record UsbDeviceInfo(String path, int vendor_id, int product_id, int class_code, int subclass_code, int protocol_code, int usb_version, int release_number, String manufacturer, String product, String serial_number, int bus_number, int address, UsbSpeed bus_speed, int max_packet_size0, int active_configuration, java.util.List<UsbConfigurationInfo> configurations, boolean has_access) implements GMExtWire.ITypedStruct
{
    public static final int CODEC_ID = 4;
    @Override
    public void encode(GMExtWire.IByteWriter b)
    {
        UsbDeviceInfoCodec.write(b, this);
    }
}
