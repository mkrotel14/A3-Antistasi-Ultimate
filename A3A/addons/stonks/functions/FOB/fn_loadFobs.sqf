#include "..\..\script_component.hpp"

if (!isServer) exitWith {};
params ["_plugins"];

// No payload is normal for saves from before Stonks.
private _snapshot = _plugins getOrDefault [STK_FOB_SAVE_KEY, [STK_FOB_SAVE_VERSION, []]];
STK_fobs = [];
STK_fobSaveWritable = _snapshot call STK_fnc_isValidFobSave;

if (!STK_fobSaveWritable) exitWith {
    // Preserve opaque data so a save on an older build cannot erase a newer FOB network.
    STK_lastFobSave = _snapshot;
    ["Unsupported or invalid FOB save. FOB state is read-only and the original payload will be retained.", true] call STK_fnc_log;
};

STK_lastFobSave = +_snapshot;
STK_fobs = +(_snapshot # 1);
[format ["Loaded %1 FOB records", count STK_fobs]] call STK_fnc_log;
