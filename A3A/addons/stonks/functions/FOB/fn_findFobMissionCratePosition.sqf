if (!isServer || {isRemoteExecuted}) exitWith {[]};
params ["_record", "_class"];
_record params ["", "_centre", "_heading", "", "_radius"];
if (_radius <= 0) exitWith {[]};

private _insideMap = {
    (_this select [0, 2]) findIf {_x < 1 || {_x > worldSize - 1}} == -1
};
private _canPlace = {
    (_this call _insideMap) && {_this distance2D _centre <= _radius} &&
    {!surfaceIsWater _this} && {!isOnRoad _this} && {surfaceNormal _this # 2 >= 0.96} &&
    {nearestObjects [_this, ["CAManBase", "LandVehicle", "Air", "Ship"], 1.5, true] isEqualTo []} && {
        private _ground = ATLToASL _this;
        lineIntersectsSurfaces [_ground vectorAdd [0, 0, 0.05], _ground vectorAdd [0, 0, 4], objNull, objNull, true, 1, "GEOM", "NONE"] isEqualTo []
    }
};

// Search concentric rings across the service area, including its centre and outer edge.
// The engine may move a result off the seed to avoid collision. Check the returned point,
// not the seed, against the terrain and FOB boundary before spawning there.
private _pos = [];
private _rings = ceil (_radius / 6);
for "_ring" from 0 to _rings do {
    private _distance = _radius * _ring / _rings;
    private _steps = 1 max ceil (2 * pi * _distance / 6);
    for "_step" from 0 to (_steps - 1) do {
        private _seed = _centre getPos [_distance, _heading + 360 * _step / _steps];
        if !(_seed call _insideMap) then {continue};
        private _empty = _seed findEmptyPosition [0, 6, _class];
        if (_empty isEqualTo []) then {continue};
        _empty set [2, 0];
        if (_empty call _canPlace) exitWith {_pos = _empty};
    };
    if (_pos isNotEqualTo []) exitWith {};
};
_pos
