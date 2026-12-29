#include "..\..\script_component.hpp"

Trace_1(QFUNCMAIN(fastTravelRadio),_this);
#define HIDEMAP() (if (visibleMap) then {openMap false})

params [
    ["_quickMarker", "", [""]],
    ["", objNull], // Context menu passes the requesting player in slot 1.
    ["_forcePersonal", false, [false]]
];

private _markersX = markersX + [respawnTeamPlayer];

// private _titleStr = localize "STR_A3A_fn_dialogs_ftradio_title";
private _titleStr = "Fast Travel";
if (limitedFT == 3) exitWith {[_titleStr, "Fast travel is disabled for this server."] call A3A_fnc_customHint}; // [_titleStr, localize "STR_A3A_fn_dialogs_ftradio_no_param"]
// This needs a proper stringtable ^

if (!isNil "traderMarker") then {
	_markersX pushBack traderMarker;
};

if (!isNil "isRallyPointPlaced" && {isRallyPointPlaced}) then {
	_markersX pushBack rallyPointMarker;
};

private _esHC = false;
private _selectedHC = if (_forcePersonal) then {[]} else {hcSelected player};
if (count _selectedHC > 1) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_error_only_one_hc"] call SCRT_fnc_misc_deniedHint
};

private _groupX = nil;
if (count _selectedHC == 1) then {
	_groupX = _selectedHC # 0;
	_esHC = true;
} else {
	_groupX = group player;
};
// Stonks personal travel has no squad dependency. Leave selected High Command travel unchanged.
private _personalTravel = !_esHC && {!isNil "STK_fnc_travelPersonal"};
private _traveller = player;
private _fobMarkers = if (_personalTravel) then {call STK_fnc_getFobTravelMarkers} else {[]};
_markersX append _fobMarkers;

private _checkForPlayer = false;
if (!_esHC and {(limitedFT == 1 or limitedFT == 2)}) then {_checkForPlayer = true};
private _boss = if (_personalTravel) then {_traveller} else {leader _groupX};

if (!_personalTravel && {_boss != player} && {!_esHC}) then {_groupX = player};

if (_esHC && {{isPlayer _x} count units _groupX > 1}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_error_player"] call SCRT_fnc_misc_deniedHint;
};

if (player != player getVariable ["owner",player]) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_controlai"] call SCRT_fnc_misc_deniedHint;
};

if (!_esHC and !isNil {vehicle player getVariable "SA_Tow_Ropes"}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_towing"] call SCRT_fnc_misc_deniedHint;
};

if (!isNil "A3A_FFPun_Jailed" && {(getPlayerUID player) in A3A_FFPun_Jailed}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_ff"] call SCRT_fnc_misc_deniedHint;
};

private _units = if (_personalTravel) then {[_traveller]} else {units _groupX};
private _travelRequest = if (_personalTravel) then {[_traveller] call STK_fnc_getTravelSubject} else {[objNull, ""]};
_travelRequest params ["_travelSubject", "_travelDenial"];
if (_travelDenial != "") exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", _travelDenial] call SCRT_fnc_misc_deniedHint;
};

if (!_personalTravel && {_units findIf {
	private _vehicle = objectParent _x;
	private _driver = driver _vehicle;

	(!isNull _vehicle) && {
		_vehicle isKindOf "Boat" || !canMove _vehicle || {
			if !(_vehicle isKindOf "StaticWeapon") then[{
				!isPlayer _driver && isNull _driver
			}, {
				isNull objectParent leader _groupX || { objectParent leader _groupX isNotEqualTo attachedTo _vehicle }
			}]
		}
	}
} != -1}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_multiple"] call SCRT_fnc_misc_deniedHint;
};

positionTel = [];

if (_quickMarker == "") then {[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_click"] call A3A_fnc_customHint;};
if (!visibleMap) then {openMap true};
showCommandingMenu "";
if (_quickMarker != "") then {
	positionTel = getMarkerPos _quickMarker;
} else {
	onMapSingleClick "positionTel = _pos; true";
};

waitUntil {sleep 1; (positionTel isNotEqualTo []) or {not visibleMap}};
onMapSingleClick "";

private _positionTel = positionTel;
private _base = if (_quickMarker != "") then {_quickMarker} else {
	if (_positionTel isEqualTo []) then {""} else {[_markersX, _positionTel] call BIS_fnc_nearestPosition}
};
if (_personalTravel && {_base == respawnTeamPlayer}) then {_base = "Synd_HQ"};
if (!(_base in _markersX) || {_positionTel isEqualTo []} || {_positionTel distance2D getMarkerPos _base > 500}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_missclick"] call SCRT_fnc_misc_deniedHint;
};
if (!isNil "rallyPointMarker" && {_base == rallyPointMarker}) exitWith {
	HIDEMAP();
	[] spawn SCRT_fnc_rally_travelToRallyPoint;
};

private _areEnemiesNearby = false;

if (_esHC && {_units findIf {[getPosATL _x] call A3A_fnc_enemyNearCheck} != -1}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_enemiesnear_group"] call SCRT_fnc_misc_deniedHint;
};

if (!_esHC && {!fastTravelEnemyCheck && {[getPosATL player] call A3A_fnc_enemyNearCheck}}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_enemiesnear_individual"] call SCRT_fnc_misc_deniedHint;
};

if (!_esHC && {fastTravelEnemyCheck && {_units findIf {[getPosATL _x] call A3A_fnc_enemyNearCheck} != -1}}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_enemiesnear_group"] call SCRT_fnc_misc_deniedHint;
};

if (!_esHC && {!isNull objectParent player && {driver objectParent player != player}}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_only_drivers"] call SCRT_fnc_misc_deniedHint;
};

private _traderExists = !(isNil "traderMarker");
if (_traderExists && {_base == traderMarker && {isTraderQuestAssigned || !isTraderQuestCompleted}}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_trader_locked"] call SCRT_fnc_misc_deniedHint;
};

private _rebelMarkers = if (!isNil "traderMarker") then {["Synd_HQ", traderMarker]} else {["Synd_HQ"]};
private _isFob = _base in _fobMarkers;
private _isValidTargetLocation = _isFob || {_base in (_rebelMarkers + airportsX + milbases)};

if (_checkForPlayer && limitedFT == 1 && !_isValidTargetLocation) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_limited"] call SCRT_fnc_misc_deniedHint;
};

private _atFriendlyTravelOrigin = {
	private _rebelLocations = (_rebelMarkers + airportsX + milbases) select { sidesX getVariable [_x, sideUnknown] == teamPlayer };
	private _origins = if (_personalTravel) then {_rebelLocations + (call STK_fnc_getFobTravelMarkers)} else {_rebelLocations};
	_origins findIf {player distance2D getMarkerPos _x < 50} != -1
};
if (_checkForPlayer && {limitedFT == 2} && {!_isValidTargetLocation || {!(call _atFriendlyTravelOrigin)}}) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_limited_to_between_destinations"] call SCRT_fnc_misc_deniedHint;
};

if ((sidesX getVariable [_base,sideUnknown]) in [Occupants, Invaders]) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_enemy_zone"] call SCRT_fnc_misc_deniedHint; 
	HIDEMAP();
};
if (_base in forcedSpawn) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_enemy_attack"] call SCRT_fnc_misc_deniedHint; 
	HIDEMAP();
};

if ([getMarkerPos _base] call A3A_fnc_enemyNearCheck) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_enemy_surrounding"] call A3A_fnc_customHint; 
	HIDEMAP();
};

private _destinationMarkerPos = getMarkerPos _base;
private _positionX = [_destinationMarkerPos, 10, random 360] call BIS_Fnc_relPos;
private _distanceX = round (((position _boss) distance _positionX)/200);

if (_personalTravel) exitWith {
	HIDEMAP();
	private _denial = [_traveller, _travelSubject, _positionX, _distanceX, "STR_hints_FT_timer", {
		if (limitedFT == 3) exitWith {"Fast travel is disabled for this server."};
		if ((_isFob && {!(_base in (call STK_fnc_getFobTravelMarkers))}) || {getMarkerPos _base isNotEqualTo _destinationMarkerPos}) exitWith {
			"The fast travel destination is no longer available."
		};
		if (_traderExists && {_base == traderMarker && {isTraderQuestAssigned || !isTraderQuestCompleted}}) exitWith {
			localize "STR_A3A_Dialogs_fast_travel_trader_locked"
		};
		if (limitedFT == 1 && {!_isValidTargetLocation}) exitWith {localize "STR_A3A_Dialogs_fast_travel_limited"};
		if ((sidesX getVariable [_base, sideUnknown]) in [Occupants, Invaders]) exitWith {localize "STR_A3A_Dialogs_fast_travel_no_enemy_zone"};
		if (_base in forcedSpawn) exitWith {localize "STR_A3A_Dialogs_fast_travel_no_enemy_attack"};
		if ([getPosATL _traveller] call A3A_fnc_enemyNearCheck) exitWith {localize "STR_A3A_Dialogs_fast_travel_enemiesnear_individual"};
		if ([_destinationMarkerPos] call A3A_fnc_enemyNearCheck) exitWith {localize "STR_A3A_Dialogs_fast_travel_no_enemy_surrounding"};
		if (limitedFT == 2 && {!_isValidTargetLocation || {!(call _atFriendlyTravelOrigin)}}) exitWith {
			localize "STR_A3A_Dialogs_fast_travel_limited_to_between_destinations"
		};
		""
	}] call STK_fnc_travelPersonal;
	if (_denial != "") exitWith {[localize "STR_A3A_Dialogs_fast_travel_header", _denial] call SCRT_fnc_misc_deniedHint};
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_hints_FT_dest"] call A3A_fnc_customHint;
	['off'] call SCRT_fnc_ui_toggleMenuBlur;
};

private _forcedX = false;

if (!_esHC) then {
	disableUserInput true; 
	cutText [format [localize "STR_hints_FT_timer", _distanceX],"BLACK",1]; 
} else {
	[localize "STR_A3A_Dialogs_fast_travel_header", format [localize "STR_A3A_Dialogs_fast_travel_moving_hc_group",groupId _groupX]] call A3A_fnc_customHint; 
	sleep _distanceX;
};

if (!_esHC) then {
	private _timePassed = 0;
	while {_timePassed < _distanceX} do {
		cutText [format [localize "STR_hints_FT_timer", (_distanceX - _timePassed)],"BLACK",0.0001];
		sleep 1;
		_timePassed = _timePassed + 1;
	};
};

if (_checkForPlayer and !_isValidTargetLocation) exitWith {
	[localize "STR_A3A_Dialogs_fast_travel_header", format [localize "STR_A3A_Dialogs_fast_travel_cancel",groupId _groupX]] call A3A_fnc_customHint;
};

private _movedUnits = units _groupX;
private _ftUnits = [];
{
	private _unit = _x;
	if (isPlayer _unit && {_unit isNotEqualTo player}) then { continue };

	_unit allowDamage false;
	_ftUnits pushBack _unit;

	private _vehicle = objectParent _unit;
	if (!isNull _vehicle) then {
		if (driver _vehicle isEqualTo _unit) then {
			private _pos = ([_positionX, typeOf _vehicle, 100] call SCRT_fnc_common_findSafePositionForVehicle) select 0;
			if (isNil "_pos" || {_pos isEqualTo []}) exitWith {
				[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_A3A_Dialogs_fast_travel_no_empty_position"] call SCRT_fnc_misc_deniedHint
			};
			_vehicle setPos _pos;
		};
		if ((_vehicle isKindOf "StaticWeapon") and (!isPlayer (leader _unit))) then {
			private _pos = _positionX findEmptyPosition [10,100,typeOf _vehicle];
			_vehicle setPosATL _pos;
		};
	} else {
		if (!(_unit getVariable ["incapacitated",false])) then {
			_positionX = _positionX findEmptyPosition [1,50,typeOf _unit];
			_unit setPosATL _positionX;
			if (isPlayer leader _unit) then {_unit setVariable ["rearming",false]};
			_unit doWatch objNull;
			_unit doFollow leader _unit;
		} else {
			_positionX = _positionX findEmptyPosition [1,50,typeOf _unit];
			_unit setPosATL _positionX;
		};
	};
} forEach _movedUnits;
if (!_esHC) then {
	disableUserInput false;
	cutText["","BLACK IN",0.1];
	[localize "STR_A3A_Dialogs_fast_travel_header", localize "STR_hints_FT_dest"] call A3A_fnc_customHint;
} else {
	[localize "STR_A3A_Dialogs_fast_travel_header", format [localize "STR_A3A_Dialogs_fast_travel_arrived_hc",groupId _groupX]] call A3A_fnc_customHint;
};

if (_forcedX) then {
	forcedSpawn deleteAt (forcedSpawn find _base);
};

if (!_esHC) then { HIDEMAP() };

[{
	_this apply { _x allowDamage true };
	['off'] call SCRT_fnc_ui_toggleMenuBlur;
}, _ftUnits, 5] call CBA_fnc_waitAndExecute;

nil;
