// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbError
{
    Ok((int)0),
    InvalidHandle((int)-1),
    InvalidArgument((int)-2),
    NotFound((int)-3),
    AccessDenied((int)-4),
    OpenFailed((int)-5),
    IoFailed((int)-6),
    Disconnected((int)-7),
    Unsupported((int)-8),
    Busy((int)-9),
    Timeout((int)-10),
    Stall((int)-11),
    Overflow((int)-12),
    Cancelled((int)-13),
    NotReady((int)-14),
    NoDriver((int)-15),
    NoActivity((int)-100);

    private final int value;
    private UsbError(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbError from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbError.Ok;
            case -1:
                return UsbError.InvalidHandle;
            case -2:
                return UsbError.InvalidArgument;
            case -3:
                return UsbError.NotFound;
            case -4:
                return UsbError.AccessDenied;
            case -5:
                return UsbError.OpenFailed;
            case -6:
                return UsbError.IoFailed;
            case -7:
                return UsbError.Disconnected;
            case -8:
                return UsbError.Unsupported;
            case -9:
                return UsbError.Busy;
            case -10:
                return UsbError.Timeout;
            case -11:
                return UsbError.Stall;
            case -12:
                return UsbError.Overflow;
            case -13:
                return UsbError.Cancelled;
            case -14:
                return UsbError.NotReady;
            case -15:
                return UsbError.NoDriver;
            case -100:
                return UsbError.NoActivity;
            default:
                return null;
        }
    }
}