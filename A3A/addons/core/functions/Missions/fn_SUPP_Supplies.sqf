#include "..\..\script_component.hpp"

params ["_markerX", ["_fobRequest", [], [[]]]];

//Mission: Logistic supplies
if (!isServer) exitWith {};

private _fromFob = _fobRequest isNotEqualTo [];
if (_fromFob && {isRemoteExecuted}) exitWith {Warning("Rejected a remote FOB context on SUPP_Supplies")};
private _recipient = if (_fromFob) then {_fobRequest # 2} else {theBoss};
private _hintHeader = localize "STR_A3A_Missions_SUPP_Supplies_tip_header";
private _reply = {
	if (_fromFob) then {Info_2("FOB Supply Run (city %1): %2",_markerX,_this)};
	[_hintHeader, _this, true] remoteExecCall ["A3A_fnc_customHint", _recipient];
};

// HQ and FOB runs acquire the same lock on the server without yielding.
private _locked = false;
isNil {
	if (!(missionNamespace getVariable ["A3A_supplyMissionActive", false]) && {!_fromFob || {!("SUPP" in A3A_activeTasks)}}) then {
		missionNamespace setVariable ["A3A_supplyMissionActive", true, true];
		_locked = true;
	};
};
if (!_locked) exitWith {localize "STR_A3U_supplies_already_active" call _reply};

private _crateClass = "Land_FoodSacks_01_cargo_brown_F";
private _truckX = objNull;
private _fobName = "";
private _failure = "";
if (_fromFob) then {
	// Revalidate and place without yielding, so the FOB or crate spot can't change in between.
	isNil {
		if (isNil "A3A_missionOriginHook") exitWith {_failure = "The mission origin extension is unavailable on the server."};
		([_fobRequest, [_markerX, _crateClass]] call A3A_missionOriginHook) params ["", "_name", "_pos", "_rejection"];
		if (_rejection != "") exitWith {_failure = _rejection};
		_fobName = _name;
		_truckX = createVehicle [_crateClass, _pos, [], 0, "CAN_COLLIDE"];
		if (isNull _truckX) exitWith {_failure = "A crate position was found, but the server could not create the supply crate."};
		_truckX setPosATL _pos;

	};
};
if (_fromFob && {isNull _truckX}) exitWith {
	missionNamespace setVariable ["A3A_supplyMissionActive", nil, true];
	_failure call _reply;
};

private _groups = [];
private _difficultX = random 10 < tierWar;
private _positionX = getMarkerPos _markerX;

private _faction = Faction(Occupants);

private _limit = if (_difficultX) then {
	30 call SCRT_fnc_misc_getTimeLimit
} else {
	60 call SCRT_fnc_misc_getTimeLimit
};
_limit params ["_dateLimitNum", "_displayTime"];

private _nameDest = [_markerX] call A3A_fnc_localizar;
private _taskId = "";
private _description = if (_fromFob) then {
	format ["Pick up the supply crate at %1. Deliver it to the centre of %2, unload it and distribute the supplies before %3.", _fobName, _nameDest, _displayTime]
} else {
	format [localize "STR_A3A_Missions_SUPP_Supplies_task_desc", _nameDest, _displayTime]
};
private _taskCreated = false;
isNil {
	_taskId = "SUPP" + str A3A_taskCount;
	_taskCreated = [[teamPlayer,civilian],_taskId,[_description,format [localize "STR_A3A_Missions_SUPP_Supplies_task_header", _nameDest],_markerX],_positionX,false,0,true,"Heal",true] call BIS_fnc_taskCreate;
	if (_taskCreated || {!_fromFob}) then {[_taskId, "SUPP", "CREATED"] call A3A_fnc_taskUpdate};
};
if (_fromFob && {!_taskCreated}) exitWith {
	deleteVehicle _truckX;
	missionNamespace setVariable ["A3A_supplyMissionActive", nil, true];
	"The server could not create the Supply Run task. Try requesting it again." call _reply;
};
if (!_fromFob) then {
	private _pos = (getMarkerPos respawnTeamPlayer) findEmptyPosition [1,50,_crateClass];
	_truckX = _crateClass createVehicle _pos;
};
_truckX enableRopeAttach true;
_truckX allowDamage false;
[_truckX] call A3A_Logistics_fnc_addLoadAction;
_truckX addAction ["Delivery infos",
	{
		private _text = format [localize "STR_A3A_Missions_SUPP_Supplies_tip",(_this select 0) getVariable "destinationX"];
		[localize "STR_A3A_Missions_SUPP_Supplies_tip_header", _text] remoteExecCall ["A3A_fnc_customHint",_this select 2];
	},
	nil,
	0,
	false,
	true,
	"",
	"(isPlayer _this) and (_this == _this getVariable ['owner',objNull])"
];
[_truckX, teamPlayer] call A3A_fnc_AIVEHinit;
_truckX setVariable ["destinationX",_nameDest,true];
if (_fromFob) then {
	format ["Supply crate ready at %1. Deliver it to %2.", _fobName, _nameDest] call _reply;
};

[_truckX,localize "STR_marker_supply_box"] spawn A3A_fnc_inmuneConvoy;

waitUntil {sleep 1; dateToNumber date > _dateLimitNum or {spawner getVariable _markerX != 2}};

if ((spawner getVariable _markerX != 2) and {(sidesX getVariable [_markerX,sideUnknown] != teamPlayer)}) then {
	private _typeGroup = [
	_faction get "groupPoliceTeam",
		_faction get "groupPoliceSquad"
	] select _difficultX;

	private _groupX = [_positionX, Occupants, _typeGroup] call A3A_fnc_spawnGroup;
	[_groupX, "Patrol_Area", 25, 100, 250, true, _positionX, false] call A3A_fnc_patrolLoop;
	{[_x] call A3A_fnc_NATOinit} forEach units _groupX;

	_groups pushBack _groupX;
};

waitUntil {sleep 1; (dateToNumber date > _dateLimitNum) or ((_truckX distance _positionX < 40) and (isNull attachedTo _truckX) and (isNull ropeAttachedTo _truckX)) or (isNull _truckX)};

private _bonus = [1, 2] select (_difficultX);
if ((dateToNumber date > _dateLimitNum) or {isNull _truckX}) then {
	[_taskId, "SUPP", "FAILED"] call A3A_fnc_taskSetState;
	[5*_bonus,0,_positionX] remoteExec ["A3A_fnc_citySupportChange",2];
	[-10*_bonus,theBoss] call A3A_fnc_addScorePlayer;
} else {
	private _countX = [180, 90] select (_difficultX);

	if (_difficultX && {spawner getVariable _markerX != 2 && {(sidesX getVariable [_markerX,sideUnknown] != teamPlayer)}}) then {
		Info("Rebels in area, spawning additional group.");

		private _typeGroup = [
			_faction get "groupPoliceSquad",
			selectRandom ([_faction, "groupsTierSquads", 0] call SCRT_fnc_unit_flattenTier)
		] select _difficultX;

		private _group2Position = [_positionX, 450, 700, 0, 0] call BIS_fnc_findSafePos;
		private _groupX2 = [_group2Position, Occupants, _typeGroup] call A3A_fnc_spawnGroup;
		{[_x] call A3A_fnc_NATOinit} forEach units _groupX2;
		_groups pushBack _groupX2;

		private _groupX2WP = _groupX2 addWaypoint [(position _truckX), 0];
		_groupX2WP setWaypointType "MOVE";
		_groupX2WP setWaypointCombatMode "YELLOW";
		_groupX2WP setWaypointSpeed "FULL";
	};

	{private _friendX = _x;
		if (captive _friendX) then {
			[_friendX,false] remoteExec ["setCaptive",0,_friendX];
			_friendX setCaptive false;
		};
		{
			if (side _x == Occupants and _x distance _positionX < distanceSPWN) then {
				if (_x distance _positionX < 300) then {_x doMove _positionX} else {_x reveal [_friendX,4]};
			};
			if ((side _x == civilian) and (_x distance _positionX < 300) and (isNull objectParent _x)) then {_x doMove position _truckX};
		} forEach allUnits;
	} forEach ([300,0,_truckX,teamPlayer] call A3A_fnc_distanceUnits);

	while {_countX > 0 and {dateToNumber date < _dateLimitNum and {!isNull _truckX}}} do {
		while {(_countX > 0) and (_truckX distance _positionX < 40) and ({[_x] call A3A_fnc_canFight} count ([80,0,_truckX,teamPlayer] call A3A_fnc_distanceUnits) == count ([80,0,_truckX,teamPlayer] call A3A_fnc_distanceUnits)) and (allUnits findIf {(side _x == Occupants) and (_x distance _truckX < 50)} == -1) and (dateToNumber date < _dateLimitNum) and (isNull attachedTo _truckX)} do {
			
			// --- NEW: Custom Hint Loop ---
			private _timerText = format ["<t size='1.25' align='center'>%1:<br/>%2s</t>", localize "STR_A3U_rebuild_time_remaining", _countX];
			{
				if (isPlayer _x) then {
					[
						[localize "STR_A3A_Missions_SUPP_Supplies_tip_header", _timerText],
						{
							params ["_header", "_text"];
							if (isNil "A3A_customHint_MSGs") then { A3A_customHint_MSGs = []; };
							private _topIndex = (count A3A_customHint_MSGs) - 1;
							
							// If the top hint is already our timer, just change the text silently. Otherwise push it.
							if (_topIndex >= 0 && {(A3A_customHint_MSGs select _topIndex) select 0 == _header}) then {
								(A3A_customHint_MSGs select _topIndex) set [1, parseText _text];
								A3A_customHint_UpdateTime = serverTime;
							} else {
								[_header, _text, true] call A3A_fnc_customHint;
							};
						}
					] remoteExec ["call", _x];
				};
			} forEach ([80,0,_truckX,teamPlayer] call A3A_fnc_distanceUnits);
			
			sleep 1;
			_countX = _countX - 1;
		};
		if (_countX > 0) then {
			if (((_truckX distance _positionX > 40) or (not([80,1,_truckX,teamPlayer] call A3A_fnc_distanceUnits)) or (allUnits findIf {(side _x == Occupants) and (_x distance _truckX < 50)} != -1)) and (alive _truckX)) then {
				
				// Clear the timer and push a standard custom hint warning
				{
					if (isPlayer _x) then {
						[true] remoteExec ["A3A_fnc_customHintDismiss", _x];
						[localize "STR_A3A_Missions_SUPP_Supplies_tip_header", "Stay close to the crate, and clean all BLUFOR presence in the surroundings or count will restart", false] remoteExec ["A3A_fnc_customHint", _x];
					};
				} forEach ([100,0,_truckX,teamPlayer] call A3A_fnc_distanceUnits);

			};
			waitUntil {sleep 1; ((_truckX distance _positionX < 40) and ([80,1,_truckX,teamPlayer] call A3A_fnc_distanceUnits) and (allUnits findIf {(side _x == Occupants) and (_x distance _truckX < 50)} == -1)) or (dateToNumber date > _dateLimitNum) or (isNull _truckX)};
		};
		if (_countX < 1) exitWith {};
	};

	// Clean up the timer from the hint box when completed
	{
		if (isPlayer _x) then {
			[true] remoteExec ["A3A_fnc_customHintDismiss", _x];
		};
	} forEach ([100,0,_truckX,teamPlayer] call A3A_fnc_distanceUnits);

	if ((dateToNumber date < _dateLimitNum) and !(isNull _truckX)) then {
		[localize "STR_A3A_Missions_SUPP_Supplies_tip_header", format [localize "STR_A3A_Missions_SUPP_Supplies_success", _nameDest], false] remoteExec ["A3A_fnc_customHint",[teamPlayer,civilian]];
		[_taskId, "SUPP", "SUCCEEDED"] call A3A_fnc_taskSetState;
		{ 
			[15*_bonus,_x] call A3A_fnc_addScorePlayer;
    		[300*_bonus,_x] call A3A_fnc_addMoneyPlayer;
		} forEach (call SCRT_fnc_misc_getRebelPlayers);
		[5*_bonus,theBoss] call A3A_fnc_addScorePlayer;
    	[100*_bonus,theBoss, true] call A3A_fnc_addMoneyPlayer;
		[0,5*_bonus,_markerX] remoteExec ["A3A_fnc_citySupportChange",2];
		Debug("aggroEvent | Rebels won a supply mission");
		[Occupants, -10, 60] remoteExec ["A3A_fnc_addAggression",2];
	} else {
		[_taskId, "SUPP", "FAILED"] call A3A_fnc_taskSetState;
		[5*_bonus,0,_positionX] remoteExec ["A3A_fnc_citySupportChange",2];
		[-10*_bonus,theBoss] call A3A_fnc_addScorePlayer;
	};
};

// Release the lockout flag before deleting the vehicle
missionNamespace setVariable ["A3A_supplyMissionActive", nil, true];

deleteVehicle _truckX;
private _emptybox = "Land_Pallet_F" createVehicle (getPos _truckX);
[_emptybox, true] remoteExec[QFUNCMAIN(despawnQueueEntity), 2];

[_taskId, "SUPP", 900] spawn A3A_fnc_taskDelete;
