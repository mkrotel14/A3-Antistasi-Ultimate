class A3A_Background;
class A3A_TitlebarText;
class A3A_Text;
class A3A_Listbox;
class A3A_Button;

class STK_FobStaticShop
{
    idd = -1;
    movingEnable = 0;

    class controlsBackground
    {
        class Panel: A3A_Background
        {
            idc = -1;
            x = "safeZoneX + safeZoneW * 0.33";
            y = "safeZoneY + safeZoneH * 0.25";
            w = "safeZoneW * 0.34";
            h = "safeZoneH * 0.50";
        };
    };

    class controls
    {
        class Title: A3A_TitlebarText
        {
            idc = -1;
            text = "FOB Static Weapons";
            x = "safeZoneX + safeZoneW * 0.33";
            y = "safeZoneY + safeZoneH * 0.25";
            w = "safeZoneW * 0.34";
            h = "safeZoneH * 0.04";
        };
        class PurchaseNote: A3A_Text
        {
            idc = -1;
            text = "Uncrewed weapons spawn near the flag.";
            x = "safeZoneX + safeZoneW * 0.34";
            y = "safeZoneY + safeZoneH * 0.30";
            w = "safeZoneW * 0.32";
            h = "safeZoneH * 0.03";
        };
        class Weapons: A3A_Listbox
        {
            idc = 101;
            x = "safeZoneX + safeZoneW * 0.34";
            y = "safeZoneY + safeZoneH * 0.34";
            w = "safeZoneW * 0.32";
            h = "safeZoneH * 0.33";
        };
        class Cancel: A3A_Button
        {
            idc = 2;
            text = "$STR_DISP_CANCEL";
            x = "safeZoneX + safeZoneW * 0.34";
            y = "safeZoneY + safeZoneH * 0.69";
            w = "safeZoneW * 0.11";
            h = "safeZoneH * 0.045";
        };
        class Buy: Cancel
        {
            idc = 102;
            text = "Buy Selected";
            x = "safeZoneX + safeZoneW * 0.55";
        };
    };
};
