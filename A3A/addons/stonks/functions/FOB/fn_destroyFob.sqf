if (!isServer) exitWith {};
params ["_core"];
private _id = _core getVariable ["STK_fobId", ""];
private _objects = STK_fobObjects getOrDefault [_id, []];
if (_objects isEqualTo [] || {_objects # 0 != _core}) exitWith {};
[_id, false] call STK_fnc_removeFob;
[format ["FOB %1 was destroyed and removed from services and travel", _id]] call STK_fnc_log;
