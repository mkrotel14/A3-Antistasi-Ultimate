if (!isServer || {isRemoteExecuted}) exitWith {};
params ["_id", "_success", "_message"];

isNil {
    if (_id != (STK_orbitalOperation getOrDefault ["id", -1])) exitWith {};
    private _operation = STK_orbitalOperation;
    STK_orbitalOperation = createHashMap;
    private _pod = _operation getOrDefault ["pod", objNull];
    if (_success) then {
        [{params ["_pod"]; if (!isNull _pod) then {deleteVehicle _pod}}, [_pod], 120] call CBA_fnc_waitAndExecute;
    } else {
        {
            [[_x, _id, "abort"], "STK_fnc_orbitalClientTransit", [_x]] call STK_fnc_sendOrbitalClient;
        } forEach (_operation getOrDefault ["invited", []]);
        if (!isNull _pod) then {deleteVehicle _pod};
        private _group = _operation getOrDefault ["group", grpNull];
        if (!isNull _group) then {deleteVehicle (units _group); deleteGroup _group};
    };

    if (_operation getOrDefault ["charged", false]) then {
        if (!_success) then {
            (_operation get "costs") params ["_support", "_airstrike", "_hr", "_resources"];
            supportPoints = supportPoints + _support;
            bombRuns = bombRuns + _airstrike;
            publicVariable "supportPoints";
            publicVariable "bombRuns";
            [_hr, _resources] spawn A3A_fnc_resourcesFIA;
            _message = _message + " Support costs refunded.";
        };
        supportCooldown = false;
        publicVariable "supportCooldown";
    };
    private _commander = _operation get "commander";
    if (isPlayer _commander) then {["Orbital Drop", _message] remoteExecCall ["A3A_fnc_customHint", owner _commander]};
};
