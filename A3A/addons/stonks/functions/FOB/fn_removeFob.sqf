if (!isServer) exitWith {};
params ["_id", "_disband"];
private _index = STK_fobs findIf {(_x # 0) == _id && {(_x # 3) == "active"}};
if (_index == -1) exitWith {};

private _objects = STK_fobObjects getOrDefault [_id, []];
// Retain the ID so a stale menu or laptop cannot address a replacement FOB.
(STK_fobs # _index) set [3, ["destroyed", "disbanded"] select _disband];
STK_fobObjects deleteAt _id;
[_id] call STK_fnc_clearFobDefenders;
STK_fobGarrisons deleteAt _id;
STK_fobEmplacements deleteAt _id;
STK_fobArsenalPositions deleteAt _id;
deleteMarker _id;
// A destroyed core can leave a wreck; disbanding a live FOB clears its footprint.
deleteVehicle (_objects select [([1, 0] select _disband)]);
call STK_fnc_publishFobs;
