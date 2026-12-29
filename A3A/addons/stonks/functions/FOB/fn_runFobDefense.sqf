if (!isServer || {isRemoteExecuted}) exitWith {};
params ["_task", "_id", "_core", "_site", "_side", "_settings"];
if (STK_fobDefenseActive != _id) exitWith {};

private _position = getPosATL _core;
private _name = markerText _id;
private _warning = 0 max round getNumber (_settings >> "warningSeconds");
private _hold = 5 max getNumber (_settings >> "holdSeconds");
private _captureRadius = 1 max round getNumber (_settings >> "captureRadius");
private _captureInfantry = 1 max round getNumber (_settings >> "captureInfantry");
private _captureSeconds = 1 max round getNumber (_settings >> "captureSeconds");
private _title = format [localize "STR_STK_FobDefense_Title", _name];
private _notify = {[_title, _this] remoteExecCall ["A3A_fnc_customHint", teamPlayer]};
private _canContest = {
    (_this call A3A_fnc_canFight) && {lifeState _this != "INCAPACITATED"} && {!(_this getVariable ["ACE_isUnconscious", false])}
};
private _removalResult = {
    private _index = STK_fobs findIf {(_x # 0) == _id};
    if (_index < 0) exitWith {"CANCELED"};
    switch (STK_fobs # _index # 3) do {
        case "disbanded": {"CANCELED"};
        case "destroyed": {"FAILED"};
        default {["FAILED", ""] select (alive _core)};
    }
};
private _groups = [];
private _support = [];
private _taskCreated = false;
private _captured = false;

private _result = call {
    private _removal = call _removalResult;
    if (_removal != "") exitWith {_removal};
    [teamPlayer, _task, [
        format [localize "STR_STK_FobDefense_Description", _name, _warning, ceil (_hold / 60), _captureInfantry, _captureRadius, _captureSeconds],
        _title,
        _name
    ], _position, "CREATED", 5, true, "Defend", true] call BIS_fnc_taskCreate;
    _taskCreated = [_task] call BIS_fnc_taskExists;
    if (!_taskCreated) exitWith {"CANCELED"};
    [format ["FOB defense %1: warning at %2; hostile site %3", _task, _id, _site]] call STK_fnc_log;

    private _launchAt = time + _warning;
    waitUntil {
        sleep 1;
        time >= _launchAt || {call _removalResult != ""}
    };
    _removal = call _removalResult;
    if (_removal != "") exitWith {_removal};
    if (_site in destroyedSites || {sidesX getVariable [_site, sideUnknown] != _side} || {teamPlayer getFriend _side >= 0.6}) exitWith {"CANCELED"};

    // Spawn on a connected land approach, not on top of players or another FOB.
    private _bearing = _position getDir (markerPos _site);
    private _staging = [];
    {
        private _seed = _position getPos [800, _bearing + _x];
        private _candidate = [_seed, 0, 120, 4, 0, 0.35, 0, [], [[0,0,0], [0,0,0]]] call BIS_fnc_findSafePos;
        if (_candidate isEqualTo [0,0,0] || {surfaceIsWater _candidate} || {
            (_candidate select [0,2]) findIf {_x <= 0 || {_x >= worldSize}} != -1
        } || {allPlayers findIf {alive _x && {_x distance2D _candidate < 250}} != -1} || {
            STK_fobs findIf {(_x # 3) == "active" && {(_x # 1) distance2D _candidate < 250}} != -1
        } || {_candidate distance2D (markerPos "Synd_HQ") < 250} || {
            !([_candidate, _position] call A3A_fnc_arePositionsConnected)
        }) then {continue};
        _staging = _candidate;
        break;
    } forEach [0, 30, -30, 60, -60, 90, -90];
    if (_staging isEqualTo []) exitWith {
        [format ["FOB defense %1: no land approach clear of players and friendly bases", _task], true] call STK_fnc_log;
        "CANCELED"
    };

    private _faction = [A3A_faction_inv, A3A_faction_occ] select (_side == Occupants);
    private _rosters = ([_faction, "groupsTierSquads"] call SCRT_fnc_unit_flattenTier) select {_x isNotEqualTo []};
    if (_rosters isEqualTo []) exitWith {"CANCELED"};
    private _warLevel = tierWar;
    private _groupCount = 1 + floor (((_warLevel - 1) max 0) / 4) + parseNumber (A3A_activePlayerCount >= 5);
    private _attackers = [];
    for "_i" from 1 to (3 min _groupCount) do {
        if (call _removalResult != "") exitWith {};
        private _group = [_staging, _side, selectRandom _rosters] call A3A_fnc_spawnGroup;
        if (isNull _group) then {continue};
        _groups pushBack _group;
        private _units = units _group;
        {[_x, "", false] call A3A_fnc_NATOinit} forEach _units;
        _attackers append _units;
        private _wp = _group addWaypoint [_position, 0];
        _wp setWaypointType "MOVE";
        _wp setWaypointCompletionRadius 20;
        _wp setWaypointBehaviour "AWARE";
        _wp setWaypointCombatMode "YELLOW";
        // Hold the captured perimeter instead of roaming away on a search-and-destroy waypoint.
        private _occupy = _group addWaypoint [_position, 0];
        _occupy setWaypointType "HOLD";
        _occupy setWaypointCombatMode "YELLOW";
        _group setCurrentWaypoint _wp;
    };
    _removal = call _removalResult;
    if (_removal != "") exitWith {_removal};
    if (_attackers isEqualTo []) exitWith {"CANCELED"};
    _support = [_core, _staging, _position, _bearing, _site, _side, _faction, _warLevel, _settings] call STK_fnc_spawnFobRaidSupport;
    [format ["FOB defense %1 (War Level %2): %3 infantry, support %4", _task, _warLevel, count _attackers, _support apply {typeOf (_x # 0)}]] call STK_fnc_log;

    private _deadline = time + _hold;
    private _nextPressureAt = time + 5;
    private _captureStarted = -1;
    private _outcome = "";
    while {_outcome == ""} do {
        sleep 1;
        _outcome = call _removalResult;
        if (_outcome != "") exitWith {};
        private _enemiesAtCore = {
            side group _x == _side && {teamPlayer getFriend _side < 0.6} && {isNull objectParent _x} && {!fleeing _x} && {_x call _canContest}
        } count (_core nearEntities ["CAManBase", _captureRadius]);
        private _underEnemyControl = _enemiesAtCore >= _captureInfantry && {
            (units teamPlayer) findIf {_x distance _core <= _captureRadius && {_x call _canContest}} == -1
        };
        if (_underEnemyControl && {_captureStarted < 0}) then {
            _captureStarted = time;
            format [localize "STR_STK_FobDefense_CaptureWarning", mapGridPosition _position, _captureSeconds] call _notify;
            [format ["FOB defense %1: capture started (%2 enemy infantry near core)", _task, _enemiesAtCore]] call STK_fnc_log;
        };
        if (!_underEnemyControl && {_captureStarted >= 0}) then {
            _captureStarted = -1;
            localize "STR_STK_FobDefense_CaptureReset" call _notify;
            [format ["FOB defense %1: capture reset", _task]] call STK_fnc_log;
        };

        // Don't award a hold or rout victory while the enemy controls the core.
        if (_captureStarted >= 0) then {
            if (time - _captureStarted >= _captureSeconds) then {
                isNil {
                    _outcome = call _removalResult;
                    if (_outcome != "") exitWith {};
                    _captured = true;
                    private _blast = getPosATL _core;
                    playSound3D ["A3\Sounds_f\weapons\explosion\explosion_mine_1.wss", _core, false, ATLToASL _blast, 2, 0.9, 450];
                    private _viewers = allPlayers select {_x distance2D _blast <= 1500};
                    if (_viewers isNotEqualTo []) then {_blast remoteExec ["SCRT_fnc_effect_createSmallExplosionEffect", _viewers]};
                    // The effect is cosmetic; damage and removal apply only to this core.
                    _core allowDamage true;
                    _core setDamage 1;
                    [_id, false] call STK_fnc_removeFob;
                    if (alive _core) then {deleteVehicle _core};
                    _outcome = "FAILED";
                };
            };
            continue;
        };

        private _fighting = _attackers select {!fleeing _x && {_x call _canContest}};
        private _supportFighting = _support findIf {
            private _vehicle = _x # 0;
            alive _vehicle && {canMove _vehicle} && {canFire _vehicle} && {(_vehicle getVariable ["ownerSide", _side]) == _side} &&
            {driver _vehicle call _canContest}
        } != -1;
        if ((count _fighting < count _attackers / 3 && {!_supportFighting}) || {time >= _deadline}) exitWith {_outcome = "SUCCEEDED"};
        // Retain close-range attrition outside a capture countdown.
        if (time >= _nextPressureAt) then {
            _nextPressureAt = time + 5;
            if ({_x distance2D _core <= 35} count _fighting >= 3) then {
                _core setDamage (1 min (damage _core + 0.025));
                if (!alive _core) then {[_core] call STK_fnc_destroyFob};
            };
        };
    };
    _outcome
};

{
    [_x] spawn A3A_fnc_enemyReturnToBase;
    // The return helper can surrender troops instead of starting a despawner.
    [_x] spawn A3A_fnc_groupDespawner;
} forEach _groups;
{
    _x params ["_vehicle", "_group", "_retreat"];
    if ((_vehicle getVariable ["ownerSide", _side]) != _side) then {continue};
    if (alive _vehicle && {canMove _vehicle} && {driver _vehicle in units _group}) then {
        // The normal return helper may not find an idle base. Give these vehicles a known egress.
        while {waypoints _group isNotEqualTo []} do {deleteWaypoint [_group, 0]};
        {_x disableAI "AUTOCOMBAT"} forEach units _group;
        _group setBehaviourStrong "CARELESS";
        _group setCombatMode "BLUE";
        private _wp = _group addWaypoint [_retreat, 0];
        _wp setWaypointType "MOVE";
        _group setCurrentWaypoint _wp;
    } else {
        [_group] spawn A3A_fnc_enemyReturnToBase;
    };
    [_group] spawn A3A_fnc_groupDespawner;
    [_vehicle] spawn A3A_fnc_vehDespawner;
} forEach _support;
if (_taskCreated) then {
    [_task, _result] call BIS_fnc_taskSetState;
    if (_result == "FAILED") then {
        localize (["STR_STK_FobDefense_Destroyed", "STR_STK_FobDefense_Captured"] select _captured) call _notify;
    };
    [{_this call BIS_fnc_deleteTask}, [_task], 300] call CBA_fnc_waitAndExecute;
};
STK_fobDefenseActive = "";
[format ["FOB defense %1: %2%3", _task, _result, ["", " (captured and demolished)"] select _captured]] call STK_fnc_log;
