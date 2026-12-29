if (!isServer || {!STK_fobSaveWritable}) exitWith {};
params ["_plugins"];
private _rows = [];
{
    if ((_x # 3) != "active") then {continue};
    private _id = _x # 0;
    private _arsenal = (STK_fobObjects getOrDefault [_id, []]) param [2, objNull];
    if (alive _arsenal && {isNull attachedTo _arsenal} && {vectorMagnitude velocity _arsenal < 0.5}) then {
        private _placement = [getPosATL _arsenal, getDir _arsenal];
        if ([_x, _placement] call STK_fnc_isValidFobArsenalPlacement) then {
            STK_fobArsenalPositions set [_id, _placement];
        };
    };
    // A save while the crate is being carried keeps its last saved valid position.
    private _saved = STK_fobArsenalPositions getOrDefault [_id, []];
    if (_saved isNotEqualTo []) then {_rows pushBack [_id, +_saved]};
} forEach STK_fobs;
_plugins set ["STK_fobArsenalPositions", _rows];
