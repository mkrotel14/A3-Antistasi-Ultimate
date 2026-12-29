// Server -> client: [podObject, phase, durationSeconds (descent) or positionATL (impact)]
if (!hasInterface || {if (isRemoteExecuted) then {remoteExecutedOwner != 2} else {!isServer}}) exitWith {};
if !(_this isEqualType [] && {count _this == 3}) exitWith {};
params ["_pod", "_phase", "_value"];
if !(_pod isEqualType objNull && {_phase isEqualType ""}) exitWith {};

private _stopTrail = {
    params ["_pod"];
    if (isNull _pod) exitWith {};
    private _trail = _pod getVariable ["STK_orbitalTrail", objNull];
    if (!isNull _trail) then { deleteVehicle _trail };
};
private _texture = ["\A3\Data_F\ParticleEffects\Universal\Universal", 16, 7, 16, 1];

switch (_phase) do {
    case "descent": {
        if (isNull _pod || {!(_value isEqualType 0 && {finite _value} && {_value > 0})}) exitWith {};
        [_pod] call _stopTrail;
        private _trail = "#particlesource" createVehicleLocal (getPosATL _pod);
        _trail attachTo [_pod, [0, 0, 1]];
        _trail setParticleParams [
            _texture, "", "Billboard", 1, 2, [0, 0, 0], [0, 0, 2],
            0, 1, 0.8, 0.2, [1.5, 4, 7],
            [[1, 0.60, 0.30, 0.6], [0.32, 0.32, 0.32, 0.35], [0.45, 0.45, 0.45, 0]],
            [1], 0, 0, "", "", _trail
        ];
        _trail setParticleRandom [0.2, [0.4, 0.4, 0.2], [0.6, 0.6, 0.5], 0, 0.4, [0, 0, 0, 0], 0, 0];
        _trail setDropInterval 0.035;
        _pod setVariable ["STK_orbitalTrail", _trail];
        [_pod, _trail, diag_tickTime + (_value min 30)] spawn {
            params ["_pod", "_trail", "_expires"];
            waitUntil { uiSleep 0.1; isNull _pod || {isNull _trail} || {diag_tickTime >= _expires} };
            if (!isNull _trail) then { deleteVehicle _trail };
        };
    };
    case "impact": {
        if !(_value isEqualType [] && {count _value == 3} && {_value findIf {!(_x isEqualType 0 && {finite _x})} == -1}) exitWith {};
        [_pod] call _stopTrail;

        // Use local emitters and a light, not an explosion or a projectile.
        private _dust = "#particlesource" createVehicleLocal _value;
        _dust setParticleParams [
            _texture, "", "Billboard", 1, 1.5, [0, 0, 0.2], [0, 0, 1],
            0, 1, 0.8, 0.5, [0.5, 2, 3.5],
            [[0.55, 0.49, 0.41, 0.45], [0.55, 0.49, 0.41, 0.25], [0.55, 0.49, 0.41, 0]],
            [1], 0, 0, "", "", _dust
        ];
        _dust setParticleRandom [0.35, [1, 1, 0.2], [2.5, 2.5, 0.7], 0, 0.4, [0, 0, 0, 0], 0, 0];
        _dust setDropInterval 0.012;
        private _burst = "#particlesource" createVehicleLocal _value;
        _burst setParticleClass "SmallDestructionFire";
        private _flash = "#lightpoint" createVehicleLocal (_value vectorAdd [0, 0, 0.5]);
        _flash setLightColor [1, 0.75, 0.45];
        _flash setLightAttenuation [0, 0, 0, 1, 1, 12];
        _flash setLightDayLight true;
        _flash setLightIntensity 700;
        [_dust, _flash, _burst] spawn {
            params ["_dust", "_flash", "_burst"];
            uiSleep 0.15;
            deleteVehicle _flash;
            uiSleep 0.3;
            deleteVehicle _burst;
            uiSleep 0.3;
            deleteVehicle _dust;
        };
    };
};
