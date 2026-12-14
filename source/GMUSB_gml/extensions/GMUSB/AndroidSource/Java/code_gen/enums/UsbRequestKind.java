// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbRequestKind
{
    Standard((int)0),
    Class((int)32),
    Vendor((int)64);

    private final int value;
    private UsbRequestKind(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbRequestKind from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbRequestKind.Standard;
            case 32:
                return UsbRequestKind.Class;
            case 64:
                return UsbRequestKind.Vendor;
            default:
                return null;
        }
    }
}