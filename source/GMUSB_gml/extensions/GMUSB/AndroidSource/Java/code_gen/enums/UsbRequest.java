// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbRequest
{
    GetStatus((int)0),
    ClearFeature((int)1),
    SetFeature((int)3),
    SetAddress((int)5),
    GetDescriptor((int)6),
    SetDescriptor((int)7),
    GetConfiguration((int)8),
    SetConfiguration((int)9),
    GetInterface((int)10),
    SetInterface((int)11),
    SynchFrame((int)12);

    private final int value;
    private UsbRequest(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbRequest from(int v)
    {
        switch (v)
        {
            case 0:
                return UsbRequest.GetStatus;
            case 1:
                return UsbRequest.ClearFeature;
            case 3:
                return UsbRequest.SetFeature;
            case 5:
                return UsbRequest.SetAddress;
            case 6:
                return UsbRequest.GetDescriptor;
            case 7:
                return UsbRequest.SetDescriptor;
            case 8:
                return UsbRequest.GetConfiguration;
            case 9:
                return UsbRequest.SetConfiguration;
            case 10:
                return UsbRequest.GetInterface;
            case 11:
                return UsbRequest.SetInterface;
            case 12:
                return UsbRequest.SynchFrame;
            default:
                return null;
        }
    }
}