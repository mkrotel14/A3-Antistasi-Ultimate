// Server-local. Return [live FOB record, rejection reason]; never use client-supplied coordinates.
if (!isServer || {isRemoteExecuted}) exitWith {[[], "The FOB request did not reach the local server dispatcher."]};
params ["_caller", "_laptop", "_sender"];
if (!isPlayer _caller || {owner _caller != _sender}) exitWith {[[], "The requesting player is no longer available."]};
if (!alive _caller || {side group _caller != teamPlayer} || {!isNull objectParent _caller} ||
    {_caller getVariable ["owner", _caller] != _caller} ||
    {_caller getVariable ["incapacitated", false]} || {lifeState _caller == "INCAPACITATED"}
) exitWith {[[], "Use the FOB laptop on foot as a conscious rebel player."]};
if (membershipEnabled && {_caller != theBoss} && {!(getPlayerUID _caller in membersX)}) exitWith {
    [[], "Only rebel members or the commander can request FOB missions."]
};
if (!(missionNamespace getVariable ["STK_fobReady", false])) exitWith {[[], "Wait until the campaign finishes loading."]};
if (!alive _laptop || {_caller distance _laptop > 5}) exitWith {[[], "The laptop is unavailable or more than 5 m away."]};

private _id = _laptop getVariable ["STK_fobId", ""];
private _objects = STK_fobObjects getOrDefault [_id, []];
if (count _objects != 5) exitWith {[[], "This laptop is not registered to a FOB."]};
_objects params ["_core", "", "", "_table", "_registeredLaptop"];
if (_laptop != _registeredLaptop || {_laptop getVariable ["STK_fobRole", ""] != "laptop"}) exitWith {[[], "Use the registered FOB laptop."]};
if (!alive _core || {!alive _table} || {attachedTo _laptop != _table}) exitWith {[[], "The FOB core or laptop table is no longer in service."]};
private _index = STK_fobs findIf {(_x # 0) == _id && {(_x # 3) == "active"}};
if (_index < 0) exitWith {[[], "This FOB is no longer active."]};
private _fob = STK_fobs # _index;
if (_caller distance2D (_fob # 1) > (_fob # 4) || {_laptop distance2D (_fob # 1) > (_fob # 4)}) exitWith {
    [[], "Both you and the laptop must be inside the FOB service area."]
};
[_fob, ""]
