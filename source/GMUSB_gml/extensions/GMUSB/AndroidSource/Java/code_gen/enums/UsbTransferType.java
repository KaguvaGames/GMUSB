// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbTransferType
{
    Control((int)0),
    Isochronous((int)1),
    Bulk((int)2),
    Interrupt((int)3);

    private final int value;
    private UsbTransferType(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbTransferType from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbTransferType.Control;
            case 1:
                return UsbTransferType.Isochronous;
            case 2:
                return UsbTransferType.Bulk;
            case 3:
                return UsbTransferType.Interrupt;
            default:
                return null;
        }
    }
}