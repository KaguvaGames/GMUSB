// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class UsbTransferResultCodec {
    private UsbTransferResultCodec()
    {
    }
    public static UsbTransferResult read(ByteBuffer b)
    {
        int transfer_id = GMExtWire.readI32(b);

        int handle = GMExtWire.readI32(b);

        UsbTransferType transfer_type = UsbTransferType.from(GMExtWire.readI32(b));

        int endpoint = GMExtWire.readI32(b);

        int error = GMExtWire.readI32(b);

        String message = GMExtWire.readString(b);

        int length = GMExtWire.readI32(b);

        int offset = GMExtWire.readI32(b);

        int requested = GMExtWire.readI32(b);

        return new UsbTransferResult(transfer_id, handle, transfer_type, endpoint, error, message, length, offset, requested);
    }

    public static void write(GMExtWire.IByteWriter b, UsbTransferResult obj)
    {
        GMExtWire.writeI32(b, obj.transfer_id());

        GMExtWire.writeI32(b, obj.handle());

        GMExtWire.writeI32(b, obj.transfer_type().value());

        GMExtWire.writeI32(b, obj.endpoint());

        GMExtWire.writeI32(b, obj.error());

        GMExtWire.writeString(b, obj.message());

        GMExtWire.writeI32(b, obj.length());

        GMExtWire.writeI32(b, obj.offset());

        GMExtWire.writeI32(b, obj.requested());

    }
}