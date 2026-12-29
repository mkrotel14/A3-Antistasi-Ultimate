// At most one ground escort and one aircraft. Use faction templates, not a fixed vehicle class.
if (!isServer || {isRemoteExecuted}) exitWith {[]};
params ["_core", "_staging", "_target", "_bearing", "_site", "_side", "_faction", "_warLevel", "_settings"];
private _validClasses = {
    params ["_keys", "_kind"];
    private _classes = [];
    {_classes append (_faction getOrDefault [_x, []])} forEach _keys;
    _classes select {
        _x isEqualType "" && {_x isKindOf _kind} && {getNumber (configFile >> "CfgVehicles" >> _x >> "isUav") == 0}
    }
};
private _inMap = {
    (_this select [0, 2]) findIf {_x < 200 || {_x > worldSize - 200}} == -1
};
private _clearOfFriendlies = {
    private _candidate = _this;
    allPlayers findIf {alive _x && {_x distance2D _candidate < 250}} == -1 && {
        STK_fobs findIf {(_x # 3) == "active" && {(_x # 1) distance2D _candidate < 250}} == -1
    } && {_candidate distance2D (markerPos "Synd_HQ") >= 250}
};
private _launches = [];

if (_warLevel >= getNumber (_settings >> "groundSupportWarLevel")) then {
    private _pool = if (_warLevel >= getNumber (_settings >> "armorSupportWarLevel")) then {
        [["vehiclesLightAPCs", "vehiclesAPCs", "vehiclesIFVs"], "LandVehicle"] call _validClasses
    } else {[]};
    if (_pool isEqualTo []) then {_pool = [["vehiclesLightArmed", "vehiclesMilitiaLightArmed"], "LandVehicle"] call _validClasses};
    if (_pool isNotEqualTo []) then {
        private _class = selectRandom _pool;
        private _roads = _staging nearRoads 180;
        private _road = if (_roads isEqualTo []) then {[]} else {[getPosATL ([_roads, _staging] call BIS_fnc_nearestPosition)]};
        private _seeds = _road + ([0, 90, 180, 270] apply {_staging getPos [30, _bearing + _x]});
        {
            private _pos = _x findEmptyPosition [0, 18, _class];
            if (_pos isEqualTo [] || {surfaceIsWater _pos} || {surfaceNormal _pos # 2 < 0.85} || {
                !(_pos call _inMap) || {!(_pos call _clearOfFriendlies)} || {!([_pos, _target] call A3A_fnc_arePositionsConnected)}
            }) then {continue};
            _pos set [2, 0];
            _launches pushBack [_class, _pos, markerPos _site];
            break;
        } forEach _seeds;
    };
};

// Factions with limited air power get this escalation a level later.
private _airDelay = parseNumber (_faction getOrDefault ["attributeLowAir", false]);
private _airPool = [];
if (_warLevel >= getNumber (_settings >> "planeSupportWarLevel") + _airDelay && {
    airportsX findIf {!(_x in destroyedSites) && {sidesX getVariable [_x, sideUnknown] == _side}} != -1
}) then {
    _airPool = [["vehiclesPlanesCAS", "vehiclesPlanesLargeCAS"], "Plane"] call _validClasses;
};
if (_airPool isEqualTo [] && {_warLevel >= getNumber (_settings >> "helicopterSupportWarLevel") + _airDelay}) then {
    _airPool = [["vehiclesHelisLightAttack", "vehiclesHelisAttack"], "Helicopter"] call _validClasses;
};
if (_airPool isNotEqualTo []) then {
    private _class = selectRandom _airPool;
    private _plane = _class isKindOf "Plane";
    private _distance = [2200, 3200] select _plane;
    {
        private _pos = _target getPos [_distance, _bearing + _x];
        if (!(_pos call _inMap) || {!(_pos call _clearOfFriendlies)}) then {continue};
        _pos set [2, [140, 280] select _plane];
        _launches pushBack [_class, _pos, +_pos];
        break;
    } forEach [0, 45, -45, 90, -90, 135, -135, 180];
};

private _support = [];
{
    if (!alive _core) exitWith {};
    _x params ["_class", "_position", "_retreat"];
    private _group = createGroup [_side, true];
    if (isNull _group) then {continue};
    private _air = _class isKindOf "Air";
    private _vehicle = createVehicle [_class, _position, [], 0, ["CAN_COLLIDE", "FLY"] select _air];
    if (isNull _vehicle) then {deleteGroup _group; continue};
    _vehicle setDir (_position getDir _target);
    if (!_air) then {_vehicle setVectorUp surfaceNormal _position};
    _vehicle setPosATL _position;
    [_group, _vehicle] call A3A_fnc_createVehicleCrew;
    if (isNull driver _vehicle || {!canFire _vehicle}) then {
        deleteVehicle units _group;
        deleteVehicle _vehicle;
        deleteGroup _group;
        continue;
    };
    {[_x, "", false] call A3A_fnc_NATOinit} forEach units _group;
    [_vehicle, _side] call A3A_fnc_AIVEHinit;
    if (_air) then {
        private _plane = _class isKindOf "Plane";
        _vehicle engineOn true;
        _vehicle flyInHeight ([100, 220] select _plane);
        private _speed = if (_plane) then {45 max (getNumber (configOf _vehicle >> "stallSpeed") / 3)} else {35};
        _vehicle setVelocityModelSpace [0, _speed, 0];
    };
    private _wp = _group addWaypoint [_target, 0];
    _wp setWaypointType "SAD";
    _wp setWaypointCombatMode "RED";
    _wp setWaypointBehaviour (["AWARE", "COMBAT"] select _air);
    _group setCurrentWaypoint _wp;
    _support pushBack [_vehicle, _group, _retreat];
} forEach _launches;
_support
