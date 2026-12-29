#include "script_component.hpp"

// The mission generator has no hard dependency on Stonks.
A3A_missionOriginHook = STK_fnc_fobMissionOriginHook;
A3A_staticFriendlyAreaHook = {
    params ["_weapon", "_limitDistance"];
    if (_weapon getVariable ["ownerSide", sideUnknown] != teamPlayer) exitWith {false};
    STK_fobs findIf {
        _x params ["_id", "_centre", "", "_state", "_radius"];
        _state == "active" && {_weapon distance2D _centre <= _radius} &&
        {_limitDistance < 0 || {_weapon distance2D _centre <= _limitDistance}} && {
            // Stock statics load after the FOB registry but before FOB objects are restored.
            !STK_fobReady || {alive ((STK_fobObjects getOrDefault [_id, [objNull]]) # 0)}
        }
    } != -1
};

A3A_externalGarrisonStaticHook = {
    params ["_weapon"];
    if (!(_weapon isKindOf "StaticWeapon") || {_weapon getVariable ["ownerSide", sideUnknown] != teamPlayer}) exitWith {false};
    private _index = STK_fobs findIf {
        _x params ["_id", "_centre", "", "_state", "_radius"];
        _state == "active" && {_weapon distance2D _centre <= _radius} &&
        {alive ((STK_fobObjects getOrDefault [_id, [objNull]]) # 0)}
    };
    if (_index < 0) exitWith {false};
    if (isNull gunner _weapon) then {
        STK_fobGarrisonRefresh pushBackUnique (STK_fobs # _index # 0);
    };
    true
};

[CBA_EVENT_SERVER_GAME_LOAD, {
    _this call STK_fnc_loadFobs;
    _this call STK_fnc_loadFobSupport;
    _this call STK_fnc_loadFobArsenals;
}] call A3A_fnc_addEventHandler;
[CBA_EVENT_SERVER_GAME_SAVE, {
    _this call STK_fnc_saveFobs;
    _this call STK_fnc_saveFobSupport;
    _this call STK_fnc_saveFobArsenals;
}] call A3A_fnc_addEventHandler;
[CBA_EVENT_SERVER_INIT_DONE, {
    isNil {
        {
            private _record = _x;
            if ((_record # 3) != "active" || {!([_record] call STK_fnc_spawnFob)}) then {continue};
            {
                if !([_record, _x, _y # 0] call STK_fnc_spawnFobEmplacement) then {
                    [format ["Unable to restore FOB %1 emplacement in slot %2", _record # 0, _x], true] call STK_fnc_log;
                };
            } forEach (+ (STK_fobEmplacements getOrDefault [_record # 0, createHashMap]));
            [_record # 0] call STK_fnc_registerFobGarrison;
        } forEach STK_fobs;
        call STK_fnc_publishFobs;
        STK_fobReady = true;
        if (STK_fobSaveWritable && {STK_fobSupportWritable} && {STK_fobPlan isNotEqualTo []}) then {call STK_fnc_spawnFobKit};
        [] call STK_fnc_publishFobPlan;
        [{call STK_fnc_tryBuildFobPlan}, 1] call CBA_fnc_addPerFrameHandler;
        [{call STK_fnc_updateFobGarrisons}, 2] call CBA_fnc_addPerFrameHandler;

        private _raids = configFile >> "STK_Settings" >> "FOB" >> "Raids";
        STK_fobDefenseNextAt = time + getNumber (_raids >> "initialGrace");
        if (getNumber (_raids >> "enabled") > 0) then {
            [{
                (_this # 0) params ["_minWarLevel", "_playerRadius"];
                if (STK_fobDefenseActive != "" || {time < STK_fobDefenseNextAt} || {tierWar < _minWarLevel}) exitWith {};
                private _rebels = allPlayers select {side group _x == teamPlayer && {_x call A3A_fnc_canFight}};
                if (_rebels isEqualTo []) exitWith {};
                private _eligible = STK_fobs select {
                    _x params ["", "_position", "", "_state"];
                    _state == "active" && {_rebels findIf {_x distance2D _position <= _playerRadius} != -1}
                };
                {
                    if ([_x # 0] call STK_fnc_startFobDefense) exitWith {};
                } forEach (_eligible call BIS_fnc_arrayShuffle);
            }, 60, [getNumber (_raids >> "minWarLevel"), getNumber (_raids >> "playerRadius")]] call CBA_fnc_addPerFrameHandler;
        };
    };
}] call A3A_fnc_addEventHandler;

addMissionEventHandler ["BuildingChanged", {
    params ["_building", "_replacement", "_isRuin"];
    if (_isRuin && {(_building getVariable ["STK_fobRole", ""]) == "core"}) then {
        [_building] call STK_fnc_destroyFob;
    };
}];

private _objects = configFile >> "STK_Settings" >> "FOB" >> "Objects";
{
    private _class = getText (_objects >> _x);
    if !(isClass (configFile >> "CfgVehicles" >> _class)) then {
        [format ["FOB configuration: invalid %1 class '%2'", _x, _class], true] call STK_fnc_log;
    };
} forEach ["core", "flag", "arsenal", "laptop"];

["Registered server campaign save/load handlers"] call STK_fnc_log;
