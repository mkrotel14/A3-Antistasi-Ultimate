#include "..\script_component.hpp"

// Scheduled client entry point for the commander disband map mode.
params [["_id", "", [""]], ["_action", "", [""]], ["_parent", displayNull, [displayNull]]];
if (!hasInterface || {_action != "disband"}) exitWith {};
if (!canSuspend) exitWith { _this spawn FUNC(STK_requestFobAction) };

private _validate = {
    if (player != theBoss || {!alive player} || {side group player != teamPlayer} ||
        {player getVariable ["incapacitated", false]} || {lifeState player == "INCAPACITATED"}
    ) exitWith {
        ["FOB Garrison", "Only the conscious faction commander can manage the garrison."] call A3A_fnc_customHint;
        []
    };
    private _sites = (missionNamespace getVariable ["STK_fobClientState", [[], []]]) # 0;
    private _index = _sites findIf { (_x # 0) == _id };
    if (_index < 0) exitWith {
        ["FOB Garrison", "This FOB is no longer active."] call A3A_fnc_customHint;
        []
    };
    _sites # _index
};

private _site = call _validate;
if (_site isEqualTo []) exitWith {};

if (isNull _parent) then { _parent = findDisplay 12 };
if (isNull _parent) exitWith {};

private _label = markerText _id;
if (_label == "") then { _label = format ["FOB %1", _id select [8]] };
private _message = format ["Disband %1 at grid %2? This removes the entire FOB and its garrison, releases the site, and refunds nothing.", _label, mapGridPosition (_site # 1)];
private _confirmed = [_message, "Disband FOB", localize "str_lib_info_yes", localize "str_lib_info_no", _parent, true] call BIS_fnc_guiMessage;

if (!_confirmed || {isNull _parent} || {(call _validate) isEqualTo []}) exitWith {};
[player, _id, _action] remoteExecCall ["STK_fnc_fobGarrisonRequest", 2];
