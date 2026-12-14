// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class UsbEndpointInfoCodec {
    private UsbEndpointInfoCodec()
    {
    }
    public static UsbEndpointInfo read(ByteBuffer b)
    {
        int address = GMExtWire.readI32(b);

        int number = GMExtWire.readI32(b);

        boolean is_in = GMExtWire.readBool(b);

        UsbTransferType transfer_type = UsbTransferType.from(GMExtWire.readI32(b));

        int max_packet_size = GMExtWire.readI32(b);

        int interval = GMExtWire.readI32(b);

        return new UsbEndpointInfo(address, number, is_in, transfer_type, max_packet_size, interval);
    }

    public static void write(GMExtWire.IByteWriter b, UsbEndpointInfo obj)
    {
        GMExtWire.writeI32(b, obj.address());

        GMExtWire.writeI32(b, obj.number());

        GMExtWire.writeBool(b, obj.is_in());

        GMExtWire.writeI32(b, obj.transfer_type().value());

        GMExtWire.writeI32(b, obj.max_packet_size());

        GMExtWire.writeI32(b, obj.interval());

    }
}