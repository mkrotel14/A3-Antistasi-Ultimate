#include "script_component.hpp"

class CfgPatches
{
    class STK_main
    {
        name = COMPONENT_NAME;
        author = "Stonks";
        units[] = {};
        weapons[] = {};
        requiredVersion = REQUIRED_VERSION;
        requiredAddons[] = {"A3A_core", "A3A_scrt", "A3A_gui", "A3A_logistics", "A3A_jeroen_arsenal", "cba_events", "cba_xeh"};
        VERSION_CONFIG;
    };
};

#include "CfgEventHandlers.hpp"
#include "CfgFunctions.hpp"
#include "STK_Settings.hpp"
#include "FobStaticShop.hpp"
