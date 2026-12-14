// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbEventType
{
    Opened((int)0),
    Closed((int)1),
    Error((int)2),
    DeviceAdded((int)3),
    DeviceRemoved((int)4);

    private final int value;
    private UsbEventType(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbEventType from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbEventType.Opened;
            case 1:
                return UsbEventType.Closed;
            case 2:
                return UsbEventType.Error;
            case 3:
                return UsbEventType.DeviceAdded;
            case 4:
                return UsbEventType.DeviceRemoved;
            default:
                return null;
        }
    }
}