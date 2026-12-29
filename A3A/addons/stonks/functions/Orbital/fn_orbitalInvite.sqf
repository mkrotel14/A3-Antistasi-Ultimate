// Server -> client: [playerObject, token, deadline (serverTime), mapGrid]
if (!hasInterface || {if (isRemoteExecuted) then {remoteExecutedOwner != 2} else {!isServer}}) exitWith {};
if !(_this isEqualType [] && {count _this == 4}) exitWith {};
params ["_unit", "_token", "_deadline", "_mapGrid"];
if !(_unit isEqualTo player && {!isNull player} && {alive _unit} && {local _unit}) exitWith {};
if !(_token isEqualType 0 && {finite _token} && {_deadline isEqualType 0} && {finite _deadline} && {_deadline > serverTime} && {_mapGrid isEqualType ""}) exitWith {};

if !(missionNamespace getVariable ["isPlayerParadropable", true]) exitWith {};

disableSerialization;
if (isNull (findDisplay 46)) exitWith {};
private _previous = uiNamespace getVariable ["STK_orbitalInvite", []];
if (_previous isNotEqualTo [] && {(_previous # 0) isEqualTo _unit} && {(_previous # 1) >= _token}) exitWith {};

// Like the stock paradrop, return to the game display so Escape reaches its handler.
closeDialog 0;
closeDialog 0;
private _display = findDisplay 46;
if (isNull _display || {serverTime >= _deadline}) exitWith {};
private _layer = "STK_OrbitalInvite" call BIS_fnc_rscLayer;
private _textLayer = "STK_OrbitalInviteText" call BIS_fnc_rscLayer;
if (_previous isNotEqualTo []) then {
    (_previous # 3) displayRemoveEventHandler ["KeyDown", _previous # 4];
    uiNamespace setVariable ["STK_orbitalInvite", nil];
};

private _handler = _display displayAddEventHandler ["KeyDown", {
    params ["_display", "_key"];
    if (_key != 1) exitWith {false};
    private _invite = uiNamespace getVariable ["STK_orbitalInvite", []];
    if (_invite isEqualTo []) exitWith {false};
    _invite params ["_unit", "_token", "_deadline", "_ownerDisplay", "_handler", "_denied"];
    if (_display isNotEqualTo _ownerDisplay || {player isNotEqualTo _unit} || {!alive _unit} || {!local _unit} || {serverTime >= _deadline}) exitWith {false};
    if (!_denied) then {
        _invite set [5, true];
        [player, _token, false] remoteExecCall ["STK_fnc_answerOrbitalInvite", 2];
        private _layer = "STK_OrbitalInvite" call BIS_fnc_rscLayer;
        missionNamespace setVariable ["STK_orbitalInviteBlackout", nil];
        ("STK_OrbitalInviteText" call BIS_fnc_rscLayer) cutText ["", "PLAIN", 0];
        _layer cutText [localize "STR_cut_text_paradrop_notification_2", "BLACK IN", 1, true, true];
    };
    true
}];
if (_handler < 0) exitWith {
    _layer cutText ["", "BLACK IN", 0.5, true];
};

private _invite = [_unit, _token, _deadline, _display, _handler, false];
uiNamespace setVariable ["STK_orbitalInvite", _invite];
private _template = localize "STR_STK_Orbital_InviteCountdown";
private _remaining = _deadline - serverTime;
private _seconds = ceil _remaining max 0;
// Repaint the text without restarting the black-screen effect.
missionNamespace setVariable ["STK_orbitalInviteBlackout", _token];
_layer cutText ["", "BLACK FADED", 0];
_textLayer cutText [format [_template, _mapGrid, _seconds], "PLAIN", 0, true, true];
[player, _token, true] remoteExecCall ["STK_fnc_answerOrbitalInvite", 2];

[_invite, _layer, _textLayer, _template, _mapGrid, _seconds, diag_tickTime + _remaining] spawn {
    disableSerialization;
    params ["_invite", "_layer", "_textLayer", "_template", "_mapGrid", "_seconds", "_expires"];
    _invite params ["_unit", "_token", "_deadline", "_display", "_handler"];
    private _done = false;
    while {!_done} do {
        uiSleep 0.1;
        // An old countdown must never remove a newer invitation's layer or input handler.
        isNil {
            if !((uiNamespace getVariable ["STK_orbitalInvite", []]) isEqualRef _invite) exitWith {_done = true};
            private _denied = _invite # 5;
            private _ownsBlackout = (missionNamespace getVariable ["STK_orbitalInviteBlackout", -1]) == _token;
            if (!_ownsBlackout || {_denied} || {isNull _display} || {diag_tickTime >= _expires} || {serverTime >= _deadline} ||
                {player isNotEqualTo _unit} || {!alive _unit} || {!local _unit}) exitWith {
                _done = true;
                uiNamespace setVariable ["STK_orbitalInvite", nil];
                if (!isNull _display) then {_display displayRemoveEventHandler ["KeyDown", _handler]};
                if (_ownsBlackout) then {
                    _textLayer cutText ["", "PLAIN", 0];
                    if (player isNotEqualTo _unit || {!alive _unit} || {!local _unit}) then {
                        missionNamespace setVariable ["STK_orbitalInviteBlackout", nil];
                        _layer cutText ["", "BLACK IN", 0.35, true];
                    };
                };
            };
            private _next = ceil (_deadline - serverTime) max 0;
            if (_next != _seconds) then {
                _seconds = _next;
                _textLayer cutText [format [_template, _mapGrid, _seconds], "PLAIN", 0, true, true];
            };
        };
    };
};

// Fallback if no start/abort message arrives for this invitation.
[{
    params ["_token", "_layer", "_textLayer"];
    if ((missionNamespace getVariable ["STK_orbitalInviteBlackout", -1]) != _token) exitWith {};
    missionNamespace setVariable ["STK_orbitalInviteBlackout", nil];
    _textLayer cutText ["", "PLAIN", 0];
    _layer cutText ["", "BLACK IN", 0.35, true];
}, [_token, _layer, _textLayer], _remaining + 8] call CBA_fnc_waitAndExecute;
