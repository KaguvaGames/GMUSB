// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.Optional;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class UsbEventCodec {
    private UsbEventCodec()
    {
    }
    public static UsbEvent read(ByteBuffer b)
    {
        UsbEventType type = UsbEventType.from(GMExtWire.readI32(b));

        int handle = GMExtWire.readI32(b);

        int error = GMExtWire.readI32(b);

        String message = GMExtWire.readString(b);

        java.util.Optional<UsbDeviceInfo> device = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            UsbDeviceInfo __opt_device = UsbDeviceInfoCodec.read(b);
            device = java.util.Optional.of(__opt_device);
        }

        return new UsbEvent(type, handle, error, message, device);
    }

    public static void write(GMExtWire.IByteWriter b, UsbEvent obj)
    {
        GMExtWire.writeI32(b, obj.type().value());

        GMExtWire.writeI32(b, obj.handle());

        GMExtWire.writeI32(b, obj.error());

        GMExtWire.writeString(b, obj.message());

        GMExtWire.writeBool(b, obj.device() != null && obj.device().isPresent());
        if (obj.device() != null && obj.device().isPresent())
        {
            UsbDeviceInfoCodec.write(b, obj.device().get());
        }

    }
}