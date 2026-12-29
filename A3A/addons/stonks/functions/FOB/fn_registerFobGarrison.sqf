if (!isServer) exitWith {};
params ["_id"];
// A friendly roster key is enough for stock casualties/recruitment. Do not add it to markersX.
private _ids = missionNamespace getVariable ["A3A_externalGarrisonLocations", []];
_ids pushBackUnique _id;
missionNamespace setVariable ["A3A_externalGarrisonLocations", _ids];
sidesX setVariable [_id, teamPlayer, true];
spawner setVariable [_id, 2];
garrison setVariable [_id, STK_fobGarrisons getOrDefault [_id, []], true];
{[_y, teamPlayer] call A3A_fnc_AIVEHinit} forEach (STK_fobWeapons getOrDefault [_id, createHashMap]);
