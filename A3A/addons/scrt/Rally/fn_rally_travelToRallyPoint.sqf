if (isNil "rallyProps" || {rallyProps isEqualTo []}) exitWith {
    [localize "STR_A3AP_rally_header", localize "STR_A3AP_rally_does_not_exists"] call SCRT_fnc_misc_deniedHint;
};

private _personalTravel = !isNil "STK_fnc_travelPersonal";
if (_personalTravel && {limitedFT == 3}) exitWith {
    [localize "STR_A3AP_rally_header", "Fast travel is disabled for this server."] call SCRT_fnc_misc_deniedHint;
};

if (!_personalTravel && {!isNull objectParent player}) exitWith {
    [localize "STR_A3AP_rally_header", localize "STR_A3AP_rally_occupied_veh"] call SCRT_fnc_misc_deniedHint;
};

if (player getVariable ["incapacitated",false] || {!alive player}) exitWith {
    [localize "STR_A3AP_rally_header", localize "STR_A3AP_rally_unconscious"] call SCRT_fnc_misc_deniedHint;
};

if (!_personalTravel && {(vehicle player getVariable "SA_Tow_Ropes") isNotEqualTo objNull}) exitWith {
    [localize "STR_A3AP_rally_header", localize "STR_A3AP_rally_tow_rope"] call SCRT_fnc_misc_deniedHint;
};

if (player != player getVariable ["owner",player]) exitWith {
    [localize "STR_A3AP_rally_header", localize "STR_A3AP_rally_no_aicontrol"] call SCRT_fnc_misc_deniedHint;
};

private _traveller = player;
private _allowFobOrigin = _personalTravel && {!isNil "STK_fnc_isAtFob"};
private _canStartHere = {
    _traveller distance2D (getMarkerPos "Synd_HQ") <= 50 || {_allowFobOrigin && {[_traveller] call STK_fnc_isAtFob}}
};
private _originDenial = if (_allowFobOrigin) then {"You must be at central HQ or an active FOB to travel to the rally point."} else {localize "STR_A3AP_rally_hq"};
if !(call _canStartHere) exitWith {
    [localize "STR_A3AP_rally_header", _originDenial] call SCRT_fnc_misc_deniedHint;
};

private _groupX = group player;
private _root = rallyPointRoot;
private _remainingTravels = _root getVariable ["remainingTravels", 0];

if (_remainingTravels < 1) exitWith {
    [localize "STR_A3AP_rally_header", localize "STR_A3AP_rally_not_enough_points"] call SCRT_fnc_misc_deniedHint;
    remoteExecCall ["SCRT_fnc_rally_deleteRallyPoint",2];
};

private _rallyPoint = rallyProps select 0;
private _rallyPosition = position _rallyPoint;

if ([position _rallyPoint, 50] call A3A_fnc_enemyNearCheck) exitWith {
    [localize "STR_A3AP_rally_header", localize "STR_A3AP_rally_enemy_surrounding"] call SCRT_fnc_misc_deniedHint;
};

private _positionX = [_rallyPosition, 10, random 360] call BIS_fnc_relPos;
private _distanceX = round (((player distance2D _positionX)/200)/2);

private _consumeTravel = {
    params ["_countBeforeTravel"];
    private _chargesLeft = 0 max (_countBeforeTravel - 1);
    _root setVariable ["remainingTravels", _chargesLeft, true];
    [rallyPointMarker] call A3A_fnc_mrkUpdate;
    if (_chargesLeft < 1) then {
        remoteExecCall ["SCRT_fnc_rally_deleteRallyPoint", 2];
    };
};

if (_personalTravel) exitWith {
    ([_traveller] call STK_fnc_getTravelSubject) params ["_subject", "_subjectDenial"];
    if (_subjectDenial != "") exitWith {[localize "STR_A3AP_rally_header", _subjectDenial] call SCRT_fnc_misc_deniedHint};

    private _denial = [_traveller, _subject, _positionX, _distanceX, "STR_cut_RP_FT_timer", {
        if (limitedFT == 3) exitWith {"Fast travel is disabled for this server."};
        if (isNull _root || {_root != (missionNamespace getVariable ["rallyPointRoot", objNull])} || {isNull _rallyPoint}) exitWith {
            localize "STR_A3AP_rally_does_not_exists"
        };
        if !(call _canStartHere) exitWith {_originDenial};
        if ([getPosATL _traveller] call A3A_fnc_enemyNearCheck) exitWith {localize "STR_A3A_Dialogs_fast_travel_enemiesnear_individual"};
        if ([_rallyPosition, 50] call A3A_fnc_enemyNearCheck) exitWith {localize "STR_A3AP_rally_enemy_surrounding"};
        if ((_root getVariable ["remainingTravels", 0]) < 1) exitWith {localize "STR_A3AP_rally_not_enough_points"};
        ""
    }] call STK_fnc_travelPersonal;
    if (_denial != "") exitWith {[localize "STR_A3AP_rally_header", _denial] call SCRT_fnc_misc_deniedHint};

    [_root getVariable ["remainingTravels", 1]] call _consumeTravel;
    [localize "STR_A3AP_rally_header", localize "STR_cut_RP_FT_success"] call A3A_fnc_customHint;
};

disableUserInput true; 
cutText [format [localize "STR_cut_RP_FT_timer", _distanceX],"BLACK",1]; 
sleep 1;

private _timePassed = 0;

while {_timePassed < _distanceX} do {
    cutText [format [localize "STR_cut_RP_FT_timer", (_distanceX - _timePassed)],"BLACK",0.0001];
    sleep 1;
    _timePassed = _timePassed + 1;
};

{
    private _unit = _x;
    if ((!isPlayer _unit) || {_unit == player}) then {
        _unit allowDamage false;
        if (!(_unit getVariable ["incapacitated",false])) then {
            _positionX = _positionX findEmptyPosition [1,25,typeOf _unit];
            _unit setPosATL _positionX;
            if (isPlayer leader _unit) then {_unit setVariable ["rearming",false]};
            _unit doWatch objNull;
            _unit doFollow leader _unit;
        } else {
            _positionX = _positionX findEmptyPosition [1,50,typeOf _unit];
            _unit setPosATL _positionX;
        };
    };
} forEach units _groupX;

disableUserInput false;
cutText [localize "STR_cut_RP_FT_success", "BLACK IN", 1];

[_remainingTravels] call _consumeTravel;

sleep 5;
{_x allowDamage true} forEach units _groupX;
