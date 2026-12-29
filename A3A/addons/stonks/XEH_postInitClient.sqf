#include "script_component.hpp"

[CBA_EVENT_CLIENT_INIT_DONE, {
    [{call STK_fnc_initFobActions}, 2] call CBA_fnc_addPerFrameHandler;
}] call A3A_fnc_addEventHandler;
