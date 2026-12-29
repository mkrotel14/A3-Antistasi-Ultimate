if (!isServer || {!isRemoteExecuted} || {isRemoteExecutedJIP} || {canSuspend}) exitWith {};
params [["_unit", objNull, [objNull]], ["_id", -1, [0]], ["_accept", false, [false]]];
if (!isPlayer _unit || {owner _unit != remoteExecutedOwner} || {_id != (STK_orbitalOperation getOrDefault ["id", -2])}) exitWith {};
if ((STK_orbitalOperation getOrDefault ["stage", ""]) != "invite" || {serverTime >= (STK_orbitalOperation get "deadline")} ||
    {!(_unit in (STK_orbitalOperation get "invited"))}
) exitWith {};

private _replies = STK_orbitalOperation get "replies";
private _uid = getPlayerUID _unit;
// Readiness can be revoked with Escape, but a decline cannot be changed back.
if (_uid != "" && {!(_uid in _replies) || {!_accept}}) then {
    _replies set [_uid, _accept && {[_unit] call STK_fnc_orbitalEligible}];
};
