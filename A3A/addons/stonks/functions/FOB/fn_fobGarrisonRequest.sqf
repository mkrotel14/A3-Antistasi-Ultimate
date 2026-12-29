// Recruitment uses the native manager. This endpoint handles FOB-only actions.
if (!isServer || {!isRemoteExecuted} || {isRemoteExecutedJIP} || {canSuspend}) exitWith {};
params [["_requester", objNull, [objNull]], ["_id", "", [""]], ["_mode", "", [""]]];
if (!isPlayer _requester || {owner _requester != remoteExecutedOwner}) exitWith {};
private _reply = {["FOB Garrison", _this] remoteExecCall ["A3A_fnc_customHint", owner _requester]};
if (_requester != theBoss || {side group _requester != teamPlayer} || {!alive _requester} ||
    {_requester getVariable ["incapacitated", false]} || {lifeState _requester == "INCAPACITATED"}
) exitWith {"Only the conscious commander can manage an FOB garrison." call _reply};
if (!STK_fobReady || {!STK_fobSaveWritable} || {!STK_fobSupportWritable}) exitWith {};
if !(_id in (missionNamespace getVariable ["A3A_externalGarrisonLocations", []])) exitWith {"This FOB is no longer active." call _reply};
if ([markerPos _id] call A3A_fnc_enemyNearCheck) exitWith {"There are enemies near this FOB." call _reply};
if (_mode == "disband") exitWith {
    [_id, true] call STK_fnc_removeFob;
    "FOB disbanded. Its slot and site are available again. No resources refunded." call _reply;
};
if (_mode != "transfer") exitWith {};
if (!([_requester, _id] call STK_fnc_isAtFob) || {leader group _requester != _requester}) exitWith {
    "Lead your squad to the FOB before transferring its AI." call _reply;
};
if (garrisonIsChanging) exitWith {"The garrison is updating. Try again in a moment." call _reply};
private _roster = +(garrison getVariable [_id, []]);
private _limit = [_id] call A3A_fnc_getGarrisonLimit;
private _stationed = 0;
{
    if (_limit >= 0 && {count _roster >= _limit}) exitWith {};
    private _type = _x getVariable ["unitType", ""];
    if (_type == "" || {isPlayer _x} || {!(_x call A3A_fnc_canFight)} || {_x == petros} || {!isNull objectParent _x} ||
        {!isNil {_x getVariable "markerX"}} || {!([_x, _id] call STK_fnc_isAtFob)}) then {continue};
    _roster pushBack _type;
    deleteVehicle _x;
    _stationed = _stationed + 1;
} forEach units group _requester;
if (_stationed == 0) exitWith {"No eligible squad AI could be transferred into this garrison." call _reply};
garrison setVariable [_id, _roster, true];
spawner setVariable [_id, 2];
format ["%1 squad AI transferred into the garrison.", _stationed] call _reply;
