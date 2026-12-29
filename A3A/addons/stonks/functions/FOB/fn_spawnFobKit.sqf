if (!isServer || {STK_fobKitIssued}) exitWith {false};
private _settings = configFile >> "STK_Settings" >> "FOB" >> "DeploymentKit";
private _class = getText (_settings >> "crate");
if (!(isClass (configFile >> "CfgVehicles" >> _class)) || {markerShape "Synd_HQ" == ""}) exitWith {false};
private _hq = markerPos "Synd_HQ";
private _restoring = STK_fobKitPlacement isNotEqualTo [];
STK_fobKitPlacement params [["_centre", _hq], ["_direction", 0]];
private _position = [];
private _hqRadius = getNumber (_settings >> "hqRadius");
{
    private _seed = _centre getPos [_x # 0, _x # 1];
    private _candidate = _seed findEmptyPosition [0, 20, _class];
    if (_candidate isEqualTo [] || {surfaceIsWater _candidate} || {
        (_candidate select [0, 2]) findIf {_x < 0 || {_x >= worldSize}} != -1
    } || {!_restoring && {_candidate distance2D _hq > _hqRadius}}) then {continue};
    _position = _candidate;
    break;
} forEach (if (_restoring) then {[[0, 0], [15, 0], [15, 90], [15, 180], [15, 270]]} else {[[15, 0], [15, 90], [15, 180], [15, 270]]});
if (_position isEqualTo []) exitWith {false};
_position resize 3;
_position set [2, 0];

private _kit = createVehicle [_class, _position, [], 0, "CAN_COLLIDE"];
if (isNull _kit) exitWith {false};
_kit setDir _direction;
_kit setPosATL _position;
_kit enableRopeAttach true;
clearWeaponCargoGlobal _kit;
clearMagazineCargoGlobal _kit;
clearItemCargoGlobal _kit;
clearBackpackCargoGlobal _kit;
_kit lockInventory true;
[_kit] call A3A_Logistics_fnc_addLoadAction;
STK_fobKit = _kit;
STK_fobKitIssued = true;
STK_fobKitPlacement = [_position, _direction];
STK_fobKitThreatAt = -1;
true
