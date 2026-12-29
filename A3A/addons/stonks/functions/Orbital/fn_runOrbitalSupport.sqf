if (!isServer || {isRemoteExecuted} || {!canSuspend}) exitWith {};
params ["_id", "_target", "_class"];
private _pending = {_id == (STK_orbitalOperation getOrDefault ["id", -1])};
if !(call _pending) exitWith {};
private _fail = {[_id, false, _this] call STK_fnc_finishOrbitalSupport};
private _operation = STK_orbitalOperation;
private _commander = _operation get "commander";
private _settings = configFile >> "STK_Settings" >> "Orbital";
if (_commander != theBoss || {!([_commander] call STK_fnc_orbitalEligible)}) exitWith {"The commander is no longer ready at HQ." call _fail};

private _paradropRoster = missionNamespace getVariable ["paradropAttendants", []];
private _invited = allPlayers select {getPlayerUID _x in _paradropRoster && {[_x] call STK_fnc_orbitalEligible}};
if (_invited isEqualTo []) exitWith {"Nobody is eligible to board near HQ." call _fail};
private _initial = [_target, 6] call STK_fnc_orbitalLandingPlan;
if !(call _pending) exitWith {};
if (_initial isEqualTo []) exitWith {"No suitable ground for the pod and infantry. Pick a clearer landing zone." call _fail};

private _deadline = serverTime + ((getNumber (_settings >> "inviteSeconds") max 5) min 25);
private _replies = createHashMap;
_operation set ["invited", _invited];
_operation set ["replies", _replies];
_operation set ["deadline", _deadline];
_operation set ["stage", "invite"];
private _grid = mapGridPosition (_initial # 0);
{[[_x, _id, _deadline, _grid], "STK_fnc_orbitalInvite", [_x]] call STK_fnc_sendOrbitalClient} forEach _invited;
waitUntil {sleep 0.25; !(call _pending) || {serverTime >= _deadline}};
if !(call _pending) exitWith {};

private _boarded = _invited select {_replies getOrDefault [getPlayerUID _x, false] && {[_x] call STK_fnc_orbitalEligible}};
{[[_x, _id, "abort"], "STK_fnc_orbitalClientTransit", [_x]] call STK_fnc_sendOrbitalClient} forEach (_invited - _boarded);
if (_boarded isEqualTo []) exitWith {"Nobody boarded or remained eligible. No resources spent." call _fail};
private _plan = [_initial # 0, 5 + count _boarded] call STK_fnc_orbitalLandingPlan;
if !(call _pending) exitWith {};
if (_plan isEqualTo []) exitWith {"The selected zone has insufficient safe dismount space. No resources spent." call _fail};
_plan params ["_centre"];

private _costs = _operation get "costs";
private _duration = ((getNumber (_settings >> "descentSeconds")) max 8) min 16;
private _altitude = 1300;
private _start = _centre vectorAdd [0, 0, _altitude];
private _pod = objNull;
private _denial = "";
isNil {
    if (_commander != theBoss || {!([_commander] call STK_fnc_orbitalEligible)}) exitWith {_denial = "The commander is no longer ready at HQ."};
    _denial = [_costs] call STK_fnc_orbitalCostDenial;
    if (_denial != "") exitWith {};
    _pod = createVehicle [_class, _start, [], 0, "CAN_COLLIDE"];
    if (isNull _pod) exitWith {_denial = "The orbital pod could not be created."};
    _operation set ["pod", _pod];
    _pod allowDamage false;
    _pod enableSimulationGlobal true;
    _pod lock 2;
    _pod setPosATL _start;

    _costs params ["_support", "_airstrike", "_hr", "_resources"];
    supportCooldown = true;
    publicVariable "supportCooldown";
    supportPoints = supportPoints - _support;
    bombRuns = bombRuns - _airstrike;
    publicVariable "supportPoints";
    publicVariable "bombRuns";
    [_hr * -1, _resources * -1] call A3A_fnc_resourcesFIA;
    _operation set ["charged", true];
    _operation set ["boarded", _boarded];
    _operation set ["stage", "flight"];
};
if (_denial != "") exitWith {_denial call _fail};

{[[_x, _id, "start"], "STK_fnc_orbitalClientTransit", [_x]] call STK_fnc_sendOrbitalClient} forEach _boarded;
private _viewers = allPlayers select {_x distance2D _centre <= 3500};
[[_pod, "descent", _duration + 2], "STK_fnc_orbitalClientEffects", _viewers] call STK_fnc_sendOrbitalClient;
private _flightStart = diag_tickTime;
private _approach = false;
while {call _pending && {!isNull _pod} && {diag_tickTime < _flightStart + _duration}} do {
    private _elapsed = diag_tickTime - _flightStart;
    private _remaining = 1 - (_elapsed / _duration);
    private _height = 0.3 + _altitude * _remaining ^ 1.6;
    private _alt = getPosATL _pod # 2;
    // Drive the descent with velocity; correct pod classes that don't simulate falling.
    if (abs (_alt - _height) > 6 || {_pod distance2D _centre > 1}) then {
        _pod setPosATL (_centre vectorAdd [0, 0, _height]);
    };
    _pod setVelocity [0, 0, -1.6 * _altitude / _duration * _remaining ^ 0.6];
    if (!_approach && {_elapsed >= _duration - 3.5}) then {
        _approach = true;
        {[[_x, _id, "approach", [_pod, _centre]], "STK_fnc_orbitalClientTransit", [_x]] call STK_fnc_sendOrbitalClient} forEach _boarded;
    };
    sleep 0.04;
};
if !(call _pending) exitWith {};
if (isNull _pod) exitWith {"The orbital pod was lost." call _fail};
private _arriving = _boarded select {[_x] call STK_fnc_orbitalEligible};
if (_arriving isEqualTo []) exitWith {"No passengers remained eligible to land." call _fail};
private _landing = [_centre, 5 + count _arriving, _pod] call STK_fnc_orbitalLandingPlan;
if !(call _pending) exitWith {};
if (_landing isEqualTo []) exitWith {"The landing zone became obstructed." call _fail};
private _spots = _landing # 1;

_pod enableSimulationGlobal false;
_pod setPosATL (_centre vectorAdd [0, 0, 0.3]);
playSound3D ["A3\Sounds_f\weapons\explosion\explosion_mine_1.wss", _pod, false, ATLToASL _centre, 1.8, 0.9, 450];
_viewers = allPlayers select {_x distance2D _centre <= 1500};
[[_pod, "impact", _centre], "STK_fnc_orbitalClientEffects", _viewers + _boarded] call STK_fnc_sendOrbitalClient;
[_pod, "open"] spawn A3A_fnc_PodsDoors;
sleep 0.65;
if !(call _pending) exitWith {};

private _group = createGroup [teamPlayer, true];
if (isNull _group) exitWith {"Unable to create the orbital infantry group." call _fail};
_operation set ["group", _group];
private _rifle = A3A_faction_reb getOrDefault ["unitRifle", ""];
if (_rifle == "") exitWith {"The faction has no valid infantry template." call _fail};
_group setGroupIdGlobal ["Orbital Infantry"];
_group setBehaviour "AWARE";
_group setCombatMode "YELLOW";
{
    private _type = A3A_faction_reb getOrDefault [_x, _rifle];
    if (_type == "") then {_type = _rifle};
    private _unit = [_group, _type, _spots # _forEachIndex, [], 0, "NONE"] call A3A_fnc_createUnit;
    if (isNull _unit) exitWith {};
    _unit setSkill 0.85;
    _unit setSkill ["aimingAccuracy", 0.55];
    _unit allowFleeing 0;
    if ((A3A_customUnitTypes getVariable [_type, []]) isNotEqualTo [] && {!isNil "A3A_rebelGear"} &&
        {!isNil "A3A_rebelGearVersion"} && {(A3A_rebelGear getOrDefault ["Version", -1]) == A3A_rebelGearVersion}) then {[_unit, 1] call A3A_fnc_equipRebel};
} forEach ["unitSL", "unitMG", "unitLAT", "unitMedic", "unitSniper"];
if !(call _pending) exitWith {};
if (count units _group != 5) exitWith {"Unable to deploy all five faction reinforcements." call _fail};


{
    [[_x, _id, "land", _spots # (_forEachIndex + 5)], "STK_fnc_orbitalClientTransit", [_x]] call STK_fnc_sendOrbitalClient;
} forEach _arriving;
{[[_x, _id, "abort"], "STK_fnc_orbitalClientTransit", [_x]] call STK_fnc_sendOrbitalClient} forEach (_boarded - _arriving);
if (_commander == theBoss && {isPlayer _commander}) then {
    [[_commander, _id, "command", _group], "STK_fnc_orbitalClientTransit", [_commander]] call STK_fnc_sendOrbitalClient;
};
[_id, true, format ["Orbital Drop complete at grid %1. Five veteran infantry deployed.", mapGridPosition _centre]] call STK_fnc_finishOrbitalSupport;
