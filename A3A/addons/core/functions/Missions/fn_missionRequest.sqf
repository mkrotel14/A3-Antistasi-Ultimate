#include "..\..\script_component.hpp"

if(!isServer) exitWith { Error("Server-only function miscalled") };

params [
    ["_type", "", [""]],
    ["_requester", clientOwner, [0]],
    ["_silent", false, [false]],
    ["_fobRequest", [], [[]]]
];

// Optional origin context is only accepted from a server-local extension endpoint.
private _fromFob = _fobRequest isNotEqualTo [];
if (_fromFob && {isRemoteExecuted}) exitWith {
    Warning("Rejected a remote FOB context on missionRequest; use the Stonks endpoint");
    if (remoteExecutedOwner >= 2) then {
        ["FOB Missions", "The FOB request did not reach the local server dispatcher."] remoteExecCall ["A3A_fnc_customHint", remoteExecutedOwner];
    };
};
private _replyFob = {
    Info_3("FOB mission %1 (owner %2): %3",_type,_requester,_this);
    ["FOB Missions", _this] remoteExecCall ["A3A_fnc_customHint", _requester];
};
if (_fromFob && {isNil "A3A_missionOriginHook"}) exitWith {"The mission origin extension is unavailable on the server." call _replyFob};
private _tryLock = {
    private _acquired = false;
    isNil {
        if (isNil "A3A_missionRequestInProgress") then {
            A3A_missionRequestInProgress = true;
            _acquired = true;
        };
    };
    _acquired
};
private _locked = call _tryLock;
if (_fromFob && {!_locked}) exitWith {"Another mission request is in progress. Try again shortly." call _replyFob};
if (!_locked) then {waitUntil {call _tryLock}};

private _origin = if (_fromFob) then {[_fobRequest] call A3A_missionOriginHook} else {[[], "", [], ""]};
_origin params ["_fobPos", "_originName", "", "_rejection"];
if (_rejection != "") exitWith {
    _rejection call _replyFob;
    A3A_missionRequestInProgress = nil;
};

if (_type in ["", "RAN"]) then {
    if (_type isEqualTo "") then { _silent = true }; // automatic mission request from resource check
    private _pool = ["CON","DES","LOG","SUPP","RES","CONVOY"] - A3A_activeTasks;
    if (_fromFob && {missionNamespace getVariable ["A3A_supplyMissionActive", false]}) then {_pool = _pool - ["SUPP"]};
    if (_fromFob && {bigAttackInProgress}) then {_pool = _pool - ["CONVOY"]};
    if (_fromFob && {_pool isEqualTo []}) exitWith {_type = nil};
    _type = selectRandom _pool;
};
if (isNil "_type" || {!_fromFob && {leader group petros != petros}}) exitWith {
    if (_fromFob) then {_type = "RAN"; "All random mission types are active or blocked right now." call _replyFob};
    A3A_missionRequestInProgress = nil;
};
if (_type in A3A_activeTasks) exitWith {
    if (_fromFob) then {localize "STR_chats_mission_request_already_type" call _replyFob} else {
        if (!_silent) then {[petros, "globalChat", localize "STR_chats_mission_request_already_type"] remoteExec ["A3A_fnc_commsMP",_requester]};
    };
    A3A_missionRequestInProgress = nil;
};

if (_fromFob && {_type == "SUPP"} && {missionNamespace getVariable ["A3A_supplyMissionActive", false]}) exitWith {
    localize "STR_A3U_supplies_already_active" call _replyFob;
    A3A_missionRequestInProgress = nil;
};


private _hostileReference = [petros, _fobPos] select _fromFob;
private _rangeCentre = if (_fromFob) then {_fobPos} else {getMarkerPos respawnTeamPlayer};
private _fobNoTarget = format ["No eligible %1 mission target within %2 m of this FOB.", _type, distanceMission];
private _dispatch = {
    if (_fromFob) then {
        Info_3("Mission origin %1 dispatching %2 with %3",_originName,_this # 1,_this # 0);
        _this call A3A_fnc_scheduler;
    } else {
        _this remoteExec ["A3A_fnc_scheduler", 2];
    };
};

private _checkRivalsTaskPossibility = {
	params ["_site"];
	_site in ([] call SCRT_fnc_rivals_getLocations) && {!("RIV_ATT" in A3A_activeTasks) && {([] call SCRT_fnc_rivals_rollProbability)}}
};

private _possibleMarkers = [];
switch (_type) do {
	case "AS": {
		//find apropriate sites
		_possibleMarkers = [airportsX + milbases + citiesX, _hostileReference, true] call A3A_fnc_findIfNearAndHostile;
		_possibleMarkers = _possibleMarkers select {spawner getVariable _x != 0};
		//add controlsX not on roads and on the 'frontier'
		private _controlsX = [controlsX, _hostileReference, true] call A3A_fnc_findIfNearAndHostile;
		private _nearbyFriendlyMarkers = markersX select {
			(getMarkerPos _x inArea [_rangeCentre, distanceMission+distanceSPWN, distanceMission+distanceSPWN, 0, false])
			and (sidesX getVariable [_x,sideUnknown] isEqualTo teamPlayer)
		};
		if (_fromFob) then {_nearbyFriendlyMarkers = _nearbyFriendlyMarkers - ["Synd_HQ"]} else {
			_nearbyFriendlyMarkers deleteAt (_nearbyFriendlyMarkers find "Synd_HQ");
		};
		{
			private _pos = getMarkerPos _x;
			if !(isOnRoad _pos) then {
				if (_nearbyFriendlyMarkers findIf {getMarkerPos _x distance _pos < distanceSPWN} != -1) then {_possibleMarkers pushBack _x};
			};
		} forEach _controlsX;

		if (_possibleMarkers isEqualTo []) then {
			if (!_silent && {!_fromFob}) then {
				[petros,"globalChat", localize "STR_chats_mission_request_no_AS"] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros,"hint", format [localize "STR_chats_mission_request_no_AS_hint_text", str distanceMission], localize "STR_chats_mission_request_header"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		} else {
			private _site = selectRandom _possibleMarkers;

			switch (true) do 
			{
				case ((random 100) < 15): 
				{
					[[_site, _fobPos],"A3A_fnc_AS_Ambush"] call _dispatch;
				};
				case (_site in airportsX): 
				{
					[[_site],"A3A_fnc_AS_Official"] call _dispatch;
				};
				case (_site in citiesX): 
				{
					if (([_site] call _checkRivalsTaskPossibility)) then {
						[[_site],"A3A_fnc_RIV_AS_Traitor"] call _dispatch;
					} else {
						private _assassinationMissions = ["A3A_fnc_AS_Traitor", 0.5];
						if (_fromFob) then {
							// Zombies can replace the selected city with an unrelated friendly city.
							if (Faction(civilian) getOrDefault ["attributeCivNonHuman", false] && {["WBK_ZombieCreatures"] call A3U_fnc_hasAddon}) then {
								_assassinationMissions append ["A3A_fnc_AS_Smasher", 0.3];
							};
						} else {
							_assassinationMissions append ["A3A_fnc_AS_Smasher", 0.3, "A3A_fnc_AS_Zombies", 0.3];
						};
						private _assassinationMission = selectRandomWeighted _assassinationMissions;
						[[_site, _fobPos],_assassinationMission] call _dispatch;
					};
				};
				default 
				{
					[[_site],"A3A_fnc_AS_SpecOP"] call _dispatch;
				};
			};
		};
	};

	case "CON": {
		//find apropriate sites
		_possibleMarkers = [outposts + milAdministrationsX + seaports + factories + resourcesX + (controlsX select {isOnRoad (getMarkerPos _x)}), _hostileReference, true] call A3A_fnc_findIfNearAndHostile;
		
		if (_possibleMarkers isEqualTo []) exitWith {
			if (!_silent && {!_fromFob}) then {
				[petros, "globalChat", localize "STR_chats_mission_request_no_CON"] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros,"hint",format [localize "STR_chats_mission_request_no_CON_hint_text", str distanceMission], localize "STR_chats_mission_request_header"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		};
		
		private _milAdmins = _possibleMarkers select {_x in milAdministrationsX };
		if (_milAdmins isNotEqualTo []) exitWith {
			private _site = selectRandom _milAdmins;
			[[_site],"A3A_fnc_CON_MilAdmin"] call _dispatch;
		};

		private _possibleFrontlineMarkers = ([airportsX + milbases + outposts + seaports + factories + resourcesX, _hostileReference, true] call A3A_fnc_findIfNearAndHostile) select {_x call A3A_fnc_isFrontlineNoFia};
		if (_possibleFrontlineMarkers isNotEqualTo []) then {
			private _site = selectRandom _possibleFrontlineMarkers;
			[[_site],"A3A_fnc_CON_Outpost_Compet"] call _dispatch;
		} else {
			private _site = selectRandom _possibleMarkers;
			[[_site],"A3A_fnc_CON_Outpost"] call _dispatch;
		};
	};

	case "DES": {
		//find apropriate sites
		_possibleMarkers = [airportsX, _hostileReference, true] call A3A_fnc_findIfNearAndHostile;
		_possibleMarkers = _possibleMarkers select {spawner getVariable _x != 0};

		private _controlsX = [controlsX select {!(isOnRoad (getMarkerPos _x))}, _hostileReference, true] call A3A_fnc_findIfNearAndHostile;
		private _nearbyFriendlyMarkers = markersX select {
			(getMarkerPos _x inArea [_rangeCentre, distanceMission+distanceSPWN, distanceMission+distanceSPWN, 0, false])
			and (sidesX getVariable [_x,sideUnknown] isEqualTo teamPlayer)
		};
		if (_fromFob) then {_nearbyFriendlyMarkers = _nearbyFriendlyMarkers - ["Synd_HQ"]} else {
			_nearbyFriendlyMarkers deleteAt (_nearbyFriendlyMarkers find "Synd_HQ");
		};
		{
			private _pos = getMarkerPos _x;
			if (_nearbyFriendlyMarkers findIf {getMarkerPos _x distance _pos < distanceSPWN} != -1) then {
				_possibleMarkers pushBack _x
			};
		} forEach _controlsX;

		//append occupants antennas to list
		{
			private _nearbyMarker = [markersX, getPos _x] call BIS_fnc_nearestPosition;
			if (
				(sidesX getVariable [_nearbyMarker,sideUnknown] == Occupants)
				&& (getPos _x distance _rangeCentre < distanceMission)
				) then {_possibleMarkers pushBack _x};
		}forEach antennas;

		if (_possibleMarkers isEqualTo []) then {
			if (!_silent && {!_fromFob}) then {
				[petros, "globalChat", localize "STR_chats_mission_request_no_DES"] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros,"hint",format [localize "STR_chats_mission_request_no_DES_hint_text", str distanceMission], localize "STR_chats_mission_request_header"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		} else {
			private _site = selectRandom _possibleMarkers;
			switch (true) do {
				case (_site in airportsX): {
					if (random 10 < 5) then {
						[[_site],"A3A_fnc_DES_Vehicle"] call _dispatch;
					} else {
						[[_site, _fobPos],"A3A_fnc_DES_Heli"] call _dispatch;
					};
				};
				case (_site in antennas): {
					[[_site],"A3A_fnc_DES_antenna"] call _dispatch;
				};
				case (_site in controlsX): {
					[[_site, _fobPos],"A3A_fnc_DES_Artillery"] call _dispatch;
				};
			};
		};
	};

	case "LOG": {
		//Add unspawned outposts for ammo trucks, and seaports for salvage
		_possibleMarkers = [seaports + outposts, _hostileReference, true] call A3A_fnc_findIfNearAndHostile;
		_possibleMarkers = _possibleMarkers select {(_x in seaports) or (spawner getVariable _x != 0)};

		private _controlsX = ([controlsX, _hostileReference, true] call A3A_fnc_findIfNearAndHostile) select {!isOnRoad (getMarkerPos _x)};
		_possibleMarkers append _controlsX;

		// Bank missions start and end at HQ, so only Petros rolls them.
		if (!_fromFob && {random 100 < 20}) then {
			{
				private _nearbyMarker = [markersX, getPos _x] call BIS_fnc_nearestPosition;
				if (
					(sidesX getVariable [_nearbyMarker,sideUnknown] != teamPlayer)
					&& (getPos _x distance _rangeCentre < distanceMission)
					) then {_possibleMarkers pushBack _x};
			} forEach banks;
		};

		if (_possibleMarkers isEqualTo []) then {
			if (!_silent && {!_fromFob}) then {
				[petros, "globalChat", localize "STR_chats_mission_request_no_LOG"] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros,"hint", format [localize "STR_chats_mission_request_no_LOG_hint_text", str distanceMission], localize "STR_chats_mission_request_header"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		} else {
			private _site = selectRandom _possibleMarkers;
			switch(true) do {
                case(_site in outposts): {
                    [[_site],"A3A_fnc_LOG_Ammo"] call _dispatch;
                };
                case(_site in banks): {
                    [[_site],"A3A_fnc_LOG_Bank"] call _dispatch;
                };
                case(_site in seaports): {
                    [[_site],"A3A_fnc_LOG_Salvage"] call _dispatch;
                };
                case(_site in controlsX): {
					private _logMissions = ["A3A_fnc_LOG_Airdrop", 0.35, "A3A_fnc_LOG_Helicrash", 0.35, "A3A_fnc_LOG_Crashsite", 0.5];
					private _logMission = selectRandomWeighted _logMissions;
					[[_site, _fobPos],_logMission] call _dispatch;
                };
                default {};
            };
		};
	};

	case "SUPP": {
		_possibleMarkers = [];
		private _weightedMarkers = [];
		{
			private _dist = getMarkerPos _x distance2D _rangeCentre;
			if (_fromFob && {_dist >= distanceMission || {markerShape _x == ""} || {isNil {server getVariable _x}}}) then {continue};
			private _supportReb = (server getVariable _x) select 3;
			if (_dist < distanceMission && _supportReb < 90) then {
				private _weight = (100 - _supportReb) * ((distanceMission - _dist) ^ 2);
				_possibleMarkers pushBack _x;
				_weightedMarkers append [_x, _weight];
			};
		}forEach (citiesX - destroyedSites);

		if (_possibleMarkers isEqualTo []) then {
			if (!_silent && {!_fromFob}) then {
				[petros, "globalChat", localize "STR_chats_mission_request_no_SUPP"] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros,"hint",format [localize "STR_chats_mission_request_no_SUPP_hint_text", str distanceMission], localize "STR_chats_mission_request_header"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		} else {
            Debug_1("City weights: %1",_weightedMarkers);
			private _site = selectRandomWeighted _weightedMarkers;

			if (_fromFob) then {
				[_site, _fobRequest] spawn A3A_fnc_SUPP_Supplies;
			} else {
				if ([_site] call _checkRivalsTaskPossibility) then {
					[[_site],"A3A_fnc_RIV_SUPP_Salvage"] call _dispatch;
				} else {
					// HQ and FOB Supply Runs share the same server-side crate lock.
					[_site] remoteExec ["A3A_fnc_SUPP_Supplies", 2];
				};
			};
		};
	};

	case "RES": {
		_possibleMarkers = [citiesX, _hostileReference, true] call A3A_fnc_findIfNearAndHostile;
		{
			private _spawner = spawner getVariable _x;
			if (_spawner != 0) then {_possibleMarkers pushBack _x};
		} forEach ([airportsX + outposts + milbases, _hostileReference, true] call A3A_fnc_findIfNearAndHostile);

		if (_possibleMarkers isEqualTo []) then {
			if (!_silent && {!_fromFob}) then {
				[petros,"globalChat","I have no rescue missions for you. Move our HQ closer to the enemy."] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros,"hint","Rescue Missions require Cities or Airports closer than 4Km from your HQ.", "Missions"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		} else {
			private _site = selectRandom _possibleMarkers;

			private _shipwreckPosition = [0,0,0];
			if (([] call A3A_fnc_isSeaportMap) && {random 100 < 20}) then {
				_shipwreckPosition = [
					(getMarkerPos _site),
					0,
					1500,
					0,
					0,
					1,
					1,
					[],
					[[0,0,0], [0,0,0]]
				] call BIS_fnc_findSafePos;
			};

			switch (true) do {
				case (_shipwreckPosition isNotEqualTo [0,0,0]): {
					[[_site, _fobPos],"A3A_fnc_RES_Shipwreck"] call _dispatch;
				};
				case (_site in citiesX && {tierWar > 3 && {sunOrMoon < 1}}): {
					[[_site, _fobPos],"A3A_fnc_RES_Informer"] call _dispatch;
				};
				case (_site in citiesX): {
					[[_site],"A3A_fnc_RES_Refugees"] call _dispatch;
				};
				default {
					if ([_site] call _checkRivalsTaskPossibility) then {
						[[_site],"A3A_fnc_RIV_RES_Prisoners"] call _dispatch;
					} else {
						if (tierWar >= 5) then {
							private _roll = round random 100;
							if(_roll < 50) then {
								[[_site],"A3A_fnc_RES_Deserters"] call _dispatch;
							} else {
								[[_site],"A3A_fnc_RES_Prisoners"] call _dispatch;
							};
						} else {
							[[_site],"A3A_fnc_RES_Prisoners"] call _dispatch;
						};
					};
				};
			};
		};
	};

	case "CONVOY": {
		if (bigAttackInProgress) exitWith {
			if (_fromFob) then {localize "STR_chats_mission_request_big_battle" call _replyFob};
			if (!_silent && {!_fromFob}) then {
				[petros,"globalChat",localize "STR_chats_mission_request_big_battle"] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros,"hint", localize "STR_chats_mission_request_no_CONVOY_battack_hint_text", localize "STR_chats_mission_request_header"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		};
		// only do the city convoys on flip?
		private _markers = (airportsX + milbases + resourcesX + factories + seaports + outposts - blackListDest);
		// Pre-filter the possible source bases to make this less n-squared
		private _possibleBases = (airportsX + outposts + milbases) select { (getMarkerPos _x) distance (_rangeCentre) < distanceMission + 3000 };
		if (_fromFob) then {
			_markers = _markers - destroyedSites;
			_possibleBases = _possibleBases - destroyedSites;
		};
		private _convoyPairs = [];
		{
			private _site = _x;
			private _distance = if (_fromFob) then {getMarkerPos _site distance2D _rangeCentre} else {getMarkerPos _site distance _rangeCentre};
			if (_distance > distanceMission) then {continue};
			if (sidesX getVariable [_site, teamPlayer] == teamPlayer) then {continue};
			private _base = [_site, _possibleBases] call A3A_fnc_findBasesForConvoy;
			if (_base != "") then {
				_possibleMarkers pushBack _site;
				_convoyPairs pushBack [_site, _base];
			};
		} forEach _markers;

		if (_possibleMarkers isEqualTo []) then
		{
			if (!_silent && {!_fromFob}) then {
				[petros, "globalChat", localize "STR_chats_mission_request_no_CONVOY"] remoteExec ["A3A_fnc_commsMP",_requester];
				[petros, "hint", localize "STR_chats_mission_request_no_CONVOY_hint_text", localize "STR_chats_mission_request_header"] remoteExec ["A3A_fnc_commsMP",_requester];
			};
		} else {
			private _convoyPair = selectRandom _convoyPairs;
			[_convoyPair,"A3A_fnc_convoy"] call _dispatch;
		};
	};

	default {
        Error_1("%1 is not an accepted task type.",_type);
	};
};

if (_fromFob) then {
    if (_possibleMarkers isEqualTo []) then {
        if !(_type == "CONVOY" && {bigAttackInProgress}) then {_fobNoTarget call _replyFob};
    } else {
        if (_type != "SUPP") then {"Petros received the request and selected a target near this FOB. Check your tasks once the mission starts." call _replyFob};
    };
};
if (_possibleMarkers isNotEqualTo []) then {
	if (!_silent && {!_fromFob}) then {
		[petros, "globalChat", localize "STR_chats_mission_request_success"] remoteExec ["A3A_fnc_commsMP",_requester]
	};
	sleep 3;			// delay lockout until the mission is registered
};
A3A_missionRequestInProgress = nil;
