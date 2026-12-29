// Server -> client: [playerObject, token, phase, value (optional)]
if (!hasInterface || {if (isRemoteExecuted) then {remoteExecutedOwner != 2} else {!isServer}}) exitWith {};
if !(_this isEqualType [] && {count _this in [3, 4]}) exitWith {};
params ["_unit", "_token", "_phase", ["_value", objNull]];
if !(_unit isEqualTo player && {!isNull player} && {local _unit}) exitWith {};
if !(_token isEqualType 0 && {finite _token} && {_phase isEqualType ""}) exitWith {};

// The commander can receive a group without being in transit.
if (_phase isEqualTo "command") exitWith {
    if (player isEqualTo (missionNamespace getVariable ["theBoss", objNull]) && {_value isEqualType grpNull} && {!isNull _value}) then {
        player hcSetGroup [_value];
    };
};

private _layer = "STK_OrbitalTransit" call BIS_fnc_rscLayer;
private _active = missionNamespace getVariable ["STK_orbitalTransit", []];
private _matches = (_active isNotEqualTo []) && {(_active select 0) isEqualTo _unit} && {(_active select 1) isEqualTo _token};

private _releaseCamera = {
    params ["_state"];
    private _camera = _state param [3, objNull];
    if (!isNull _camera) then {
        _camera cameraEffect ["terminate", "back"];
        camDestroy _camera;
    };
};

private _clearInvite = {
    if ((missionNamespace getVariable ["STK_orbitalInviteBlackout", -1]) != _token) exitWith {};
    missionNamespace setVariable ["STK_orbitalInviteBlackout", nil];
    ("STK_OrbitalInviteText" call BIS_fnc_rscLayer) cutText ["", "PLAIN", 0];
    ("STK_OrbitalInvite" call BIS_fnc_rscLayer) cutText ["", "PLAIN", 0];
};

switch (_phase) do {
    case "start": {
        if (!alive _unit || {_matches}) exitWith {};
        [_active] call _releaseCamera;
        private _transit = [_unit, _token, diag_tickTime + 45, objNull];
        missionNamespace setVariable ["STK_orbitalTransit", _transit];
        _layer cutText [localize "STR_STK_Orbital_Brace", "BLACK FADED", 0, true];
        call _clearInvite;

        [_transit, _layer, _releaseCamera] spawn {
            params ["_transit", "_layer", "_releaseCamera"];
            private _unit = _transit select 0;
            private _expires = _transit select 2;
            waitUntil {
                uiSleep 0.1;
                !((missionNamespace getVariable ["STK_orbitalTransit", []]) isEqualRef _transit)
                    || {diag_tickTime >= _expires} || {player isNotEqualTo _unit} || {!alive _unit} || {!local _unit}
            };
            // Do not let an older timer clear a newer transit's black screen.
            isNil {
                if ((missionNamespace getVariable ["STK_orbitalTransit", []]) isEqualRef _transit) then {
                    [_transit] call _releaseCamera;
                    missionNamespace setVariable ["STK_orbitalTransit", nil];
                    _layer cutText ["", "BLACK IN", 0.5, true];
                };
            };
        };
    };
    case "approach": {
        if (!_matches || {!alive _unit} || {!(_value isEqualTypeParams [objNull, []])}) exitWith {};
        _value params ["_pod", "_centre"];
        if (isNull _pod || {count _centre != 3} || {!isNull (_active # 3)}) exitWith {};
        private _eye = _centre getPos [26, 235];
        _eye set [2, 5];
        private _camera = "camera" camCreate _eye;
        if (isNull _camera) exitWith {};
        _active set [3, _camera];
        _camera cameraEffect ["internal", "back"];
        [_camera, _pod, _centre, _active] spawn {
            params ["_camera", "_pod", "_centre", "_active"];
            while {!isNull _camera && {(missionNamespace getVariable ["STK_orbitalTransit", []]) isEqualRef _active}} do {
                private _height = if (isNull _pod) then {0} else {(getPosATL _pod # 2) max 0};
                // Look along the approach, then hold on the capsule at touchdown.
                _camera camSetTarget (_centre vectorAdd [0, 0, (_height min 85) max 1.5]);
                _camera camSetFov 0.85;
                _camera camCommit 0;
                uiSleep 0.03;
            };
        };
        _layer cutText ["", "BLACK IN", 0.25, true];
    };
    case "land": {
        if (!_matches || {!alive _unit} || {diag_tickTime >= (_active select 2)}) exitWith {};
        if !(_value isEqualType [] && {count _value == 3} && {_value findIf {!(_x isEqualType 0 && {finite _x})} == -1}) exitWith {};
        if (isNull objectParent _unit && {!(_unit getVariable ["incapacitated", false])} && {lifeState _unit != "INCAPACITATED"}) then {
            _unit setPosATL _value;
        };
        [_active] call _releaseCamera;
        missionNamespace setVariable ["STK_orbitalTransit", nil];
        _layer cutText ["", "BLACK IN", 0.4, true];
    };
    case "abort": {
        call _clearInvite;
        if (!_matches) exitWith {};
        [_active] call _releaseCamera;
        missionNamespace setVariable ["STK_orbitalTransit", nil];
        _layer cutText ["", "BLACK IN", 0.5, true];
    };
};
