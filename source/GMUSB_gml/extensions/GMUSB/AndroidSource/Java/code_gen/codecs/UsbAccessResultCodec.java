// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.List;
import ${YYAndroidPackageName}.records.*;

public final class UsbAccessResultCodec {
    private UsbAccessResultCodec()
    {
    }
    public static UsbAccessResult read(ByteBuffer b)
    {
        boolean success = GMExtWire.readBool(b);

        int error = GMExtWire.readI32(b);

        String message = GMExtWire.readString(b);

        java.util.List<UsbDeviceInfo> devices = GMExtWire.readList(b, bb -> UsbDeviceInfoCodec.read(bb));

        return new UsbAccessResult(success, error, message, devices);
    }

    public static void write(GMExtWire.IByteWriter b, UsbAccessResult obj)
    {
        GMExtWire.writeBool(b, obj.success());

        GMExtWire.writeI32(b, obj.error());

        GMExtWire.writeString(b, obj.message());

        GMExtWire.writeList(b, obj.devices(), (bb, x) -> UsbDeviceInfoCodec.write(bb, x));

    }
}