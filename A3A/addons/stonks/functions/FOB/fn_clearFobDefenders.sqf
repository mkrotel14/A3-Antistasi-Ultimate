if (!isServer) exitWith {};
params ["_id"];
// Let the stock runner clean up live units and groups before another run can start.
spawner setVariable [_id, 2];
sidesX setVariable [_id, nil, true];
garrison setVariable [_id, nil, true];
private _ids = missionNamespace getVariable ["A3A_externalGarrisonLocations", []];
missionNamespace setVariable ["A3A_externalGarrisonLocations", _ids - [_id]];
STK_fobGarrisonScripts deleteAt _id;
STK_fobGarrisonRefresh = STK_fobGarrisonRefresh - [_id];
{deleteVehicle _y} forEach (STK_fobWeapons getOrDefault [_id, createHashMap]);
STK_fobWeapons deleteAt _id;
