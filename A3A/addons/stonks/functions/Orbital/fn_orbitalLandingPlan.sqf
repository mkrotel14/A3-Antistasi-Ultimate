// Return [pod touchdown, distinct dismount positions]. A second call at impact fixes the pod centre.
params ["_target", "_count", ["_pod", objNull]];
private _terrainTypes = ["BUILDING", "HOUSE", "WALL", "FENCE", "ROCK", "ROCKS", "TREE", "SMALL TREE"];
private _isClear = {
    params ["_pos", "_clearance", "_slope"];
    (_pos select [0, 2]) findIf {_x < _clearance || {_x > worldSize - _clearance}} == -1 &&
    {!surfaceIsWater _pos} && {surfaceNormal _pos # 2 >= _slope} &&
    {nearestTerrainObjects [_pos, _terrainTypes, _clearance, false, true] isEqualTo []} &&
    {((nearestObjects [_pos, ["AllVehicles", "Building", "Thing"], _clearance, true]) - [_pod]) isEqualTo []} && {
        private _ground = ATLToASL _pos;
        lineIntersectsSurfaces [_ground vectorAdd [0, 0, 0.1], _ground vectorAdd [0, 0, 12], _pod, objNull, true, 1, "GEOM", "NONE"] isEqualTo []
    }
};

private _centres = [_target];
if (isNull _pod) then {
    {
        private _distance = _x;
        for "_angle" from 0 to 315 step 45 do {
            _centres pushBack (_target getPos [_distance, _angle]);
        };
    } forEach [8, 16, 24];
};
private _result = [];
{
    private _centre = _x;
    if !([_centre, 5, 0.90] call _isClear) then {continue};
    private _spots = [];
    for "_ring" from 6 to 30 step 4 do {
        private _steps = floor (2 * pi * _ring / 4);
        for "_angleIndex" from 0 to (_steps - 1) do {
            private _pos = _centre getPos [_ring, _angleIndex * 360 / _steps];
            if ([_pos, 1.5, 0.86] call _isClear) then {
                _pos set [2, 0];
                _spots pushBack _pos;
            };
            if (count _spots >= _count) exitWith {};
        };
        if (count _spots >= _count) exitWith {};
    };
    if (count _spots >= _count) exitWith {
        _centre set [2, 0];
        _result = [_centre, _spots];
    };
} forEach _centres;
_result
