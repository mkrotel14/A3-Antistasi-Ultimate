if (!isServer) exitWith {};
params ["_plugins"];
STK_fobArsenalPositions = createHashMap;
private _rows = _plugins getOrDefault ["STK_fobArsenalPositions", []];
if !(_rows isEqualType []) exitWith {};
private _sites = createHashMapFromArray ((STK_fobs select {(_x # 3) == "active"}) apply {[_x # 0, _x]});
{
    if !(_x isEqualType [] && {count _x == 2} && {_x isEqualTypeParams ["", []]}) then {continue};
    _x params ["_id", "_placement"];
    if (_id in _sites && {[_sites get _id, _placement] call STK_fnc_isValidFobArsenalPlacement}) then {
        STK_fobArsenalPositions set [_id, +_placement];
    };
} forEach _rows;
