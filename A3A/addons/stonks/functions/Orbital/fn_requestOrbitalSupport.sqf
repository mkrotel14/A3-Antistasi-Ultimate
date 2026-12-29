if (!isServer || {!isRemoteExecuted} || {isRemoteExecutedJIP} || {canSuspend}) exitWith {};
params [["_commander", objNull, [objNull]], ["_target", [], [[]]]];
if (!isPlayer _commander || {owner _commander != remoteExecutedOwner}) exitWith {};
private _reply = {["Orbital Drop", _this] remoteExecCall ["A3A_fnc_customHint", owner _commander]};
if (!(missionNamespace getVariable ["serverInitDone", false])) exitWith {"Wait for the campaign to finish loading." call _reply};
if (_commander != theBoss || {!([_commander] call STK_fnc_orbitalEligible)}) exitWith {
    "The faction commander must be ready, on foot, and near central HQ to launch an Orbital Drop." call _reply;
};
if (count STK_orbitalOperation > 0) exitWith {"An Orbital Drop is already in progress." call _reply};

private _east = _target param [0, -1, [0]];
private _north = _target param [1, -1, [0]];
if (!finite _east || {!finite _north} || {_east < 0 || {_north < 0} || {_east >= worldSize || {_north >= worldSize}}}) exitWith {
    "Select a landing point within the map." call _reply;
};
private _position = [_east, _north, 0];
if (surfaceIsWater _position) exitWith {"Select a dry landing zone." call _reply};

private _costs = call STK_fnc_orbitalCost;
private _denial = [_costs] call STK_fnc_orbitalCostDenial;
if (_denial != "") exitWith {_denial call _reply};
private _options = (A3A_faction_reb getOrDefault ["vehiclesDropPod", []]) + [getText (configFile >> "STK_Settings" >> "Orbital" >> "fallbackPod")];
private _available = _options select {_x isEqualType "" && {isClass (configFile >> "CfgVehicles" >> _x)}};
if (_available isEqualTo []) exitWith {"This campaign has no compatible orbital pod class." call _reply};

STK_orbitalNextId = STK_orbitalNextId + 1;
private _id = STK_orbitalNextId;
STK_orbitalOperation = createHashMapFromArray [["id", _id], ["stage", "prepare"], ["commander", _commander], ["costs", _costs]];
[{_this spawn STK_fnc_runOrbitalSupport}, [_id, _position, _available # 0]] call CBA_fnc_execNextFrame;
// Recover the invitation, resources and black screens if the support script cannot finish.
[STK_fnc_finishOrbitalSupport, [_id, false, "Orbital Drop timed out."], 60] call CBA_fnc_waitAndExecute;
"Orbital request received. Checking the landing zone." call _reply;
