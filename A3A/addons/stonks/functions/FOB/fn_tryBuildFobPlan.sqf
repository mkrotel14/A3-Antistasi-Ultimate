#include "..\..\script_component.hpp"

if (!isServer || {!STK_fobReady} || {!STK_fobSaveWritable} || {!STK_fobSupportWritable} || {STK_fobPlan isEqualTo []}) exitWith {};

// A legacy plan or saved kit gets one physical crate, without another purchase.
if (!STK_fobKitIssued && {diag_tickTime >= STK_fobBuildRetryAt}) then {
    if (call STK_fnc_spawnFobKit) then {
        [] call STK_fnc_publishFobPlan;
    } else {
        STK_fobBuildRetryAt = diag_tickTime + 12;
    };
};
if (!call STK_fnc_checkFobKit || {diag_tickTime < STK_fobBuildRetryAt}) exitWith {};

STK_fobPlan params ["_position", "_direction"];
private _settings = configFile >> "STK_Settings" >> "FOB";
private _kit = STK_fobKit;
if (!isNull attachedTo _kit || {!isNull ropeAttachedTo _kit} || {isObjectHidden _kit} || {getPosATL _kit # 2 > 1} ||
    {_kit distance2D _position > getNumber (_settings >> "arrivalRadius")}
) exitWith {};
private _players = allPlayers;
private _builderIndex = _players findIf {
    alive _x && {side group _x == teamPlayer} && {isNull objectParent _x} && {!(_x getVariable ["incapacitated", false])} &&
    {lifeState _x != "INCAPACITATED"} && {_x distance _kit <= 8}
};
if (_builderIndex == -1) exitWith {};
private _builder = _players # _builderIndex;

private _failure = {
    STK_fobBuildRetryAt = diag_tickTime + 12;
    ["Stonks FOB", _this] remoteExecCall ["A3A_fnc_customHint", owner _builder];
};
private _fortifiedLevel = getNumber (_settings >> "fortifiedMinWarLevel");
if (STK_paidFobPackage # 0 == "fortified" && {tierWar < _fortifiedLevel}) exitWith {
    format ["Fortified FOB construction needs War Level %1. Your plan remains pending.", _fortifiedLevel] call _failure;
};
private _limit = call STK_fnc_fobLimit;
if ({(_x # 3) == "active"} count STK_fobs >= _limit) exitWith {
    format ["War Level %1 allows %2 active FOBs. The plan stays pending until capacity becomes available.", tierWar, _limit] call _failure;
};
private _record = [_position, _direction] call STK_fnc_fobPlannedRecord;
if !([STK_FOB_SAVE_VERSION, [_record]] call STK_fnc_isValidFobSave) exitWith {"The FOB settings are invalid." call _failure};
private _denial = [_record, _kit] call STK_fnc_validateFobPlacement;
if (_denial != "") exitWith {_denial call _failure};
if !([_record] call STK_fnc_spawnFob) exitWith {"Could not build the FOB. The paid plan is still available." call _failure};

private _id = _record # 0;
private _fortified = STK_paidFobPackage # 0 == "fortified";
if (_fortified && {
    !([_record, 4, STK_paidFobPackage # 1] call STK_fnc_spawnFobEmplacement) || {!([_record, 5, STK_paidFobPackage # 2] call STK_fnc_spawnFobEmplacement)}
}) exitWith {
    [_id] call STK_fnc_clearFobDefenders;
    STK_fobEmplacements deleteAt _id;
    deleteVehicle (STK_fobObjects get _id);
    STK_fobObjects deleteAt _id;
    deleteMarker _id;
    "Could not place both emplacements. Clear the site or cancel and select another location without paying again." call _failure;
};

// A pending plan from the old pricing already paid HR for two riflemen.
private _rifle = A3A_faction_reb getOrDefault ["unitRifle", ""];
if (_fortified && {STK_fobPlan # 3 > getNumber (_settings >> "hrCost")} && {_rifle != ""}) then {
    STK_fobGarrisons set [_id, [_rifle, _rifle]];
};
STK_fobs pushBack _record;
[_id] call STK_fnc_registerFobGarrison;
STK_fobPlan = [];
STK_paidFobPackage = [];
call STK_fnc_removeFobKit;
call STK_fnc_publishFobs;
["SUCCEEDED"] call STK_fnc_publishFobPlan;
["Stonks FOB", format ["FOB built at grid %1.", mapGridPosition _position]] remoteExecCall ["A3A_fnc_customHint", teamPlayer];
