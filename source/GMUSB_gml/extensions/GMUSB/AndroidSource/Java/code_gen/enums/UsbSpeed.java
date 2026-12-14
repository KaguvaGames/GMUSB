// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbSpeed
{
    Unknown((int)0),
    Low((int)1),
    Full((int)2),
    High((int)3),
    Super((int)4),
    SuperPlus((int)5);

    private final int value;
    private UsbSpeed(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbSpeed from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbSpeed.Unknown;
            case 1:
                return UsbSpeed.Low;
            case 2:
                return UsbSpeed.Full;
            case 3:
                return UsbSpeed.High;
            case 4:
                return UsbSpeed.Super;
            case 5:
                return UsbSpeed.SuperPlus;
            default:
                return null;
        }
    }
}