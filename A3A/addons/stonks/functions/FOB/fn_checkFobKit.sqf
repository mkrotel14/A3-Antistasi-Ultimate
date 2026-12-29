// Server-local, called before building, cancellation, and saving.
if (!isServer || {STK_fobPlan isEqualTo []} || {!STK_fobKitIssued}) exitWith {false};
private _kit = STK_fobKit;
private _carrier = attachedTo _kit;
private _tow = ropeAttachedTo _kit;
private _holder = _carrier;
if (isNull _holder) then {_holder = _tow};
if (isNull _holder) then {_holder = _kit};
private _position = getPosATL _holder;
private _settings = configFile >> "STK_Settings" >> "FOB" >> "DeploymentKit";
private _lost = {
    STK_fobPlan = [];
    STK_paidFobPackage = [];
    call STK_fnc_removeFobKit;
    ["FAILED"] call STK_fnc_publishFobPlan;
    ["FOB Deployment", _this] remoteExecCall ["A3A_fnc_customHint", teamPlayer];
    [format ["FOB deployment kit lost: %1", _this]] call STK_fnc_log;
    false
};
if (!alive _kit || {!isNull _carrier && {!(_carrier isKindOf "CAManBase")} && {!alive _carrier}}) exitWith {
    "The FOB deployment crate was destroyed or lost. The plan has failed; no refund." call _lost
};

// Save a dry ground checkpoint, never an object reference or a position in mid-air.
if ((_position # 2) <= 3 && {!surfaceIsWater _position} && {
    (_position select [0, 2]) findIf {_x < 0 || {_x >= worldSize}} == -1
}) then {
    _position set [2, 0];
    STK_fobKitPlacement = [_position, getDir _kit];
};

if (!isNull _carrier || {!isNull _tow} || {isObjectHidden _kit} || {(getPosATL _kit # 2) > 1} || {
    _kit distance2D (markerPos "Synd_HQ") <= getNumber (_settings >> "hqRadius")
}) exitWith {STK_fobKitThreatAt = -1; true};

private _enemies = _kit nearEntities ["CAManBase", getNumber (_settings >> "seizureRadius")];
if (_enemies findIf {
    private _side = side group _x;
    !isPlayer _x && {_side in [Occupants, Invaders]} && {teamPlayer getFriend _side < 0.6} && {_x call A3A_fnc_canFight}
} == -1) exitWith {STK_fobKitThreatAt = -1; true};
private _defenders = _kit nearEntities ["CAManBase", getNumber (_settings >> "contestRadius")];
if (_defenders findIf {side group _x == teamPlayer && {_x call A3A_fnc_canFight}} != -1) exitWith {STK_fobKitThreatAt = -1; true};

private _seconds = 1 max getNumber (_settings >> "seizureSeconds");
if (STK_fobKitThreatAt < 0) then {
    STK_fobKitThreatAt = time;
    ["FOB Deployment", format ["Enemy troops are securing the undefended deployment crate at grid %1. Contest or recover it within %2 seconds.", mapGridPosition _kit, _seconds]] remoteExecCall ["A3A_fnc_customHint", teamPlayer];
};
if (time - STK_fobKitThreatAt >= _seconds) exitWith {
    format ["Enemy troops confiscated the deployment crate at grid %1. The plan has failed; no refund.", mapGridPosition _kit] call _lost
};
true
