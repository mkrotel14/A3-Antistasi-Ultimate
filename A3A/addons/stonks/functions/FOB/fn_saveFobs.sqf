#include "..\..\script_component.hpp"

if (!isServer) exitWith {};
params ["_plugins"];

if (!STK_fobSaveWritable) exitWith {
    _plugins set [STK_FOB_SAVE_KEY, STK_lastFobSave];
};

private _snapshot = [STK_FOB_SAVE_VERSION, +STK_fobs];
if !(_snapshot call STK_fnc_isValidFobSave) exitWith {
    ["Invalid in-memory FOB state. Saving the last valid FOB snapshot instead.", true] call STK_fnc_log;
    _plugins set [STK_FOB_SAVE_KEY, +STK_lastFobSave];
};

STK_lastFobSave = +_snapshot;
_plugins set [STK_FOB_SAVE_KEY, _snapshot];
[format ["Prepared %1 FOB records for campaign save", count STK_fobs]] call STK_fnc_log;
