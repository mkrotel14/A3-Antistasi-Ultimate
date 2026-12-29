if (!isServer) exitWith {false};
params ["_record"];
_record params ["_id", "_centre"];
if (_id in STK_fobObjects || {toLower _id find "stk_fob_" != 0} || {markerShape _id != ""}) exitWith {
    [format ["FOB %1 could not be restored or placed: marker/ID is invalid or already in use", _id], true] call STK_fnc_log;
    false
};

private _layout = [_record] call STK_fnc_fobLayout;
if (_layout findIf {!(isClass (configFile >> "CfgVehicles" >> (_x # 0)))} != -1) exitWith {
    [format ["FOB %1 refers to an unavailable object class", _id], true] call STK_fnc_log;
    false
};

private _objects = [];
{
    _x params ["_class", "_pos", "_direction", "", "_role"];
    private _object = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
    if (isNull _object) exitWith {};
    _objects pushBack _object;
    _object setVariable ["STK_fobId", _id, true];
    _object setVariable ["STK_fobRole", _role, true];
    _object setDir _direction;
    _object setPosATL _pos;
    if (_role != "core") then {
        _object allowDamage false;
        if !(_role in ["flag", "support"]) then {_object enableSimulationGlobal false};
    };
    if (_role == "flag") then {
        private _texture = A3A_faction_reb getOrDefault ["flagTexture", ""];
        if (_texture == "") then {_texture = "a3\data_f\flags\flag_fia_co.paa"};
        _object setFlagTexture _texture;
    };
    if (_role == "arsenal") then {
        clearWeaponCargoGlobal _object;
        clearMagazineCargoGlobal _object;
        clearItemCargoGlobal _object;
        clearBackpackCargoGlobal _object;
        _object lockInventory true;
    };
} forEach _layout;
if (count _objects != count _layout) exitWith {
    deleteVehicle _objects;
    [format ["FOB %1 could not create every required object", _id], true] call STK_fnc_log;
    false
};

private _arsenalPlacement = STK_fobArsenalPositions getOrDefault [_id, []];
if ([_record, _arsenalPlacement] call STK_fnc_isValidFobArsenalPlacement) then {
    _arsenalPlacement params ["_position", "_direction"];
    private _arsenal = _objects # 2;
    _arsenal setDir _direction;
    _arsenal setPosATL _position;
};

private _table = _objects # 3;
private _laptop = _objects # 4;
private _tableTop = boundingBoxReal _table # 1 # 2;
private _laptopBase = boundingBoxReal _laptop # 0 # 2;
_laptop attachTo [_table, [0, 0, _tableTop - _laptopBase]];

private _marker = createMarker [_id, _centre];
if (_marker == "") exitWith {deleteVehicle _objects; false};
_marker setMarkerTypeLocal "mil_flag";
_marker setMarkerColorLocal "ColorIndependent";
_marker setMarkerText format ["FOB %1", _id select [8]];
STK_fobObjects set [_id, _objects];
(_objects # 0) addEventHandler ["Killed", {[_this # 0] call STK_fnc_destroyFob}];
true
