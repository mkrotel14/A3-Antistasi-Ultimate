#include "..\script_component.hpp"
/* ----------------------------------------------------------------------------
Function: A3A_ultimate_garrison_manager_fnc_recruitUnits

Description:
    Recruit/dismiss units for given location

Parameters:
    0: _location - marker name of location <STRING>
    1: _struct - structure with unit-type keys and recruitment delta <HASHMAP>

Optional:
    2: _completionKey - key to write to caller's mission namespace upon completion <STRING>

Example:

Returns:
    Nothing

Environment:
    Server, Scheduled

Author:
    UnseenKill/gor3Splatter
---------------------------------------------------------------------------- */
TRACE_1(QFUNC(recruitUnits),_this);

if !assert(isServer) exitWith { ERROR_1("function ""%1"" not called on server",QFUNC(recruitUnits)) };
if !assert(canSuspend) exitWith { ERROR_1("function ""%1"" was `remoteExecCall`'ed",QFUNC(recruitUnits)) };

if !assert(params[
    ["_location", nil, [""]],
    ["_struct", nil, [createHashMap]]
]) exitWith {};

private _completionKey = param[2, nil, [""]];
private _moneyDelta = 0;
private _hrDelta = 0;
private _garrison = garrison getVariable _location;
private _garrisonLimit = [_location] call A3A_fnc_getGarrisonLimit;
private _external = _location in (missionNamespace getVariable ["A3A_externalGarrisonLocations", []]);

try {
    if !assert(!isNil "_garrison") throw "No garrison for location";

    private _original = +_garrison;
    _garrison = +_garrison;
    if (_external) then {
        if (!isRemoteExecuted || {isRemoteExecutedJIP} || {!isPlayer theBoss} || {owner theBoss != remoteExecutedOwner} ||
            {side group theBoss != teamPlayer} || {!alive theBoss} || {theBoss getVariable ["incapacitated", false]} || {lifeState theBoss == "INCAPACITATED"}) then {
            throw "Only the conscious commander can change this garrison";
        };
        if (!(missionNamespace getVariable ["STK_fobSupportWritable", false]) || {! (missionNamespace getVariable ["STK_fobSaveWritable", false])} ||
            {sidesX getVariable [_location, sideUnknown] != teamPlayer} || {[markerPos _location] call A3A_fnc_enemyNearCheck}) then {
            throw "This FOB is unavailable for recruitment";
        };
    };

    _struct apply {
        private _unitType = _x;
        private _unitDelta = _y;
        if (_external && {!(_unitType in ["unitSL", "unitMedic", "unitSniper", "unitRifle", "unitGL", "unitMG", "unitLAT", "unitAA", "unitAT", "unitCrew", "unitExp", "unitEng"]) || {
            !(_unitDelta isEqualType 0) || {!finite _unitDelta} || {_unitDelta != floor _unitDelta} || {abs _unitDelta > 500}
        }}) then {throw "Invalid garrison recruitment order"};
        if (_external && {_unitType == "unitCrew"} && {_unitDelta > 0} && {
            (A3A_faction_reb getOrDefault ["staticMortars", []]) isEqualTo []
        }) then {throw "Your faction has no mortar for this crew"};
        private _unitName = A3A_faction_reb get _unitType;
        private _unitPrice = server getVariable _unitName;

        if !assert(!isNil "_unitName") throw format["No unit name for type ""%1""", _unitType];
        if !assert(!isNil "_unitPrice") throw format["No unit price for unit ""%1""", _unitName];

        TRACE_3(QFUNC(recruitUnits),_unitType,_unitDelta,_unitPrice);

        if (_unitDelta > 0) then {
            if (!_external && {(count _garrison + _unitDelta) > _garrisonLimit}) throw format["Garrison limit exceeded for location ""%1""; limit=%2", _location, _garrisonLimit];
            for "_i" from 1 to _unitDelta do {
                _garrison pushBack _unitName;
            };
        };

        if (_unitDelta < 0) then {
            for "_i" from 1 to abs(_unitDelta) do {
                private _index = _garrison find _unitName;
                if (_external && {_index < 0}) then {throw "The garrison changed; reopen it and try again"};
                if assert(_index >= 0) then {
                    _garrison deleteAt _index;
                };
            };
        };

        ADD(_moneyDelta,_unitDelta * _unitPrice);
        ADD(_hrDelta,_unitDelta);
    };

    if (_external && {_garrisonLimit >= 0} && {count _garrison > (_garrisonLimit max count _original)}) then {throw "Garrison limit exceeded"};
    private _hrAvail = server getVariable "hr";
    private _moneyAvail = server getVariable "resourcesFIA";

    TRACE_4(QFUNC(recruitUnits),_moneyDelta,_hrDelta,_moneyAvail,_hrAvail);
    TRACE_1(QFUNC(recruitUnits),_garrison);

    private _messages = [];

    if (_moneyDelta > _moneyAvail) then {
        _messages pushBack format["Not enough money: required=%1, available=%2", _moneyDelta, _moneyAvail];
    };
    if (_hrDelta > _hrAvail) then {
        _messages pushBack format["Not enough HR: required=%1, available=%2", _hrDelta, _hrAvail];
    };

    if (_messages isNotEqualTo []) throw format["Recruitment failed: %1", _messages joinString ", "];

    if (_external) then {
        private _committed = false;
        isNil {
            if (!resourcesIsChanging && {!garrisonIsChanging} && {sidesX getVariable [_location, sideUnknown] == teamPlayer} &&
                {(garrison getVariable [_location, []]) isEqualTo _original} &&
                {(server getVariable ["hr", 0]) >= _hrDelta} && {(server getVariable ["resourcesFIA", 0]) >= _moneyDelta}) then {
                [-_hrDelta, -_moneyDelta] call A3A_fnc_resourcesFIA;
                garrison setVariable [_location, _garrison, true];
                _committed = true;
            };
        };
        if (!_committed) then {throw "Roster or faction funds changed; try again"};
    } else {
        [-_hrDelta, -_moneyDelta] call A3A_fnc_resourcesFIA;
        garrison setVariable[_location, _garrison, true];
        [_location] call A3A_fnc_mrkUpdate;
    };

    // Despawn if active garrison, then automatically respawn
	if (spawner getVariable _location isNotEqualTo 2) then {
        spawner setVariable[_location, 2];
    };

    if !(isNil "_completionKey") then {
        missionNamespace setVariable[_completionKey, true, remoteExecutedOwner];
    };
} catch {
    ERROR_2("while recruiting for ""%1"": %2",_location,_exception);

    if !(isNil "_completionKey") then {
        missionNamespace setVariable[_completionKey, _exception, remoteExecutedOwner];
    };
};

uiSleep 1.75;

nil;
