// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum UsbDescriptorType
{
    Device((int)1),
    Configuration((int)2),
    StringDescriptor((int)3),
    Interface((int)4),
    Endpoint((int)5),
    DeviceQualifier((int)6),
    Bos((int)15),
    Hid((int)33),
    Report((int)34);

    private final int value;
    private UsbDescriptorType(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static UsbDescriptorType from(int v)
    {
        switch (v)
        {
            case 1:
                return UsbDescriptorType.Device;
            case 2:
                return UsbDescriptorType.Configuration;
            case 3:
                return UsbDescriptorType.StringDescriptor;
            case 4:
                return UsbDescriptorType.Interface;
            case 5:
                return UsbDescriptorType.Endpoint;
            case 6:
                return UsbDescriptorType.DeviceQualifier;
            case 15:
                return UsbDescriptorType.Bos;
            case 33:
                return UsbDescriptorType.Hid;
            case 34:
                return UsbDescriptorType.Report;
            default:
                return null;
        }
    }
}