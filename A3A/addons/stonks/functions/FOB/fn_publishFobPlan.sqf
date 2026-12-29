if (!isServer) exitWith {};
params [["_finalState", "", [""]]];
private _active = STK_fobPlan isNotEqualTo [];
missionNamespace setVariable ["STK_fobPlanActive", _active, true];
missionNamespace setVariable ["STK_fobPaidType", STK_paidFobPackage param [0, ""], true];
private _actions = if (_active && {alive STK_fobKit}) then {
    [[if (isMultiplayer) then {netId STK_fobKit} else {STK_fobKit}, "", "deployment kit"]]
} else {[]};
missionNamespace setVariable ["STK_fobKitActions", _actions, true];

private _task = "STK_establishFob";
private _marker = "STK_PlannedFob";
if (!_active) exitWith {
    deleteMarker _marker;
    if (_finalState != "" && {[_task] call BIS_fnc_taskExists}) then {[_task, _finalState] call BIS_fnc_taskSetState};
};

if ([_task] call BIS_fnc_taskExists) then {[_task] call BIS_fnc_deleteTask};
private _position = STK_fobPlan # 0;
deleteMarker _marker;
createMarker [_marker, _position];
_marker setMarkerTypeLocal "hd_objective";
_marker setMarkerColorLocal "ColorOrange";
_marker setMarkerText "Planned FOB";
private _radius = getNumber (configFile >> "STK_Settings" >> "FOB" >> "arrivalRadius");
private _pickup = if (STK_fobKitPlacement isEqualTo []) then {"HQ"} else {format ["grid %1", mapGridPosition (STK_fobKitPlacement # 0)]};
private _description = format ["Pick up the deployment crate at %1. Any rebel can deliver it. Unload the crate within %2 m of the marked site and stay beside it on foot. The FOB builds automatically when the area is safe and clear.", _pickup, _radius];
[[teamPlayer, civilian], _task, [_description, "Establish FOB", "Planned FOB"], _position, "ASSIGNED", 0, true, "move", true] call BIS_fnc_taskCreate;
