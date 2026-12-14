// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbDirection
{
    Out((int)0),
    In((int)128);

    private final int value;
    private UsbDirection(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbDirection from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbDirection.Out;
            case 128:
                return UsbDirection.In;
            default:
                return null;
        }
    }
}