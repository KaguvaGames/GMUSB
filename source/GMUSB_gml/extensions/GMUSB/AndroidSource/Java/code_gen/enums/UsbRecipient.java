// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbRecipient
{
    Device((int)0),
    Interface((int)1),
    Endpoint((int)2),
    Other((int)3);

    private final int value;
    private UsbRecipient(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbRecipient from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbRecipient.Device;
            case 1:
                return UsbRecipient.Interface;
            case 2:
                return UsbRecipient.Endpoint;
            case 3:
                return UsbRecipient.Other;
            default:
                return null;
        }
    }
}