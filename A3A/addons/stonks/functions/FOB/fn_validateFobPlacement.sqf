params ["_record", ["_kit", objNull]];
_record params ["", "_centre", "", "", "_serviceRadius", "_spacing"];
private _settings = configFile >> "STK_Settings" >> "FOB";

if (_centre distance2D getMarkerPos "Synd_HQ" < _spacing) exitWith {
    format ["A FOB must be at least %1 m from central HQ.", _spacing]
};
private _reserveDestroyed = getNumber (_settings >> "reserveDestroyedSites") > 0;
if (STK_fobs findIf {
    ((_x # 3) == "active" || {(_x # 3) == "destroyed" && {_reserveDestroyed}}) &&
    {_centre distance2D (_x # 1) < (_spacing max (_x # 5))}
} != -1) exitWith {"This location is too close to another FOB site."};

private _buffer = getNumber (_settings >> "hostileSiteBuffer");
if (markersX findIf {
    (sidesX getVariable [_x, sideUnknown]) in [Occupants, Invaders] && {
        _centre inArea _x || {_centre distance2D getMarkerPos _x < (_buffer + ((markerSize _x # 0) max (markerSize _x # 1)))}
    }
} != -1) exitWith {"This location is too close to a hostile site."};
private _enemyRadius = enemyNearDistance max _serviceRadius;
private _nearbyEnemies = (units Occupants + units Invaders) inAreaArray [_centre, _enemyRadius, _enemyRadius];
if (_nearbyEnemies findIf {_x call A3A_fnc_canFight} != -1) exitWith {"There are enemies near this location."};

private _layout = [_record] call STK_fnc_fobLayout;
if (_layout findIf {!(isClass (configFile >> "CfgVehicles" >> (_x # 0)))} != -1) exitWith {"A required FOB object class is unavailable."};
if (_layout findIf {
    _x params ["", "_pos", "", "_radius"];
    surfaceIsWater _pos || {(surfaceNormal _pos # 2) < 0.94} || {
        nearestTerrainObjects [_pos, ["BUILDING", "HOUSE", "ROCK", "ROCKS", "TREE", "WALL", "FENCE"], _radius, false, true] isNotEqualTo []
    } || {
        (nearestObjects [_pos, ["AllVehicles", "Building", "Thing"], _radius, true]) findIf {_x != _kit} != -1
    }
} != -1) exitWith {"The FOB needs flat, clear ground. Move people, vehicles and objects out of the build area, or select another site."};

""
