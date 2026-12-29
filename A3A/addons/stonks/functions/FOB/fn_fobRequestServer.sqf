#include "..\..\script_component.hpp"

// An unscheduled command keeps approval and the one-time charge in the same server transaction.
if (!isServer || {!isRemoteExecuted} || {canSuspend}) exitWith {};
params [["_requester", objNull, [objNull]], ["_mode", "", [""]], ["_click", [], [[]]], ["_package", "standard", [""]]];
if (!isPlayer _requester || {owner _requester != remoteExecutedOwner}) exitWith {};
private _reply = {["Stonks FOB", _this] remoteExecCall ["A3A_fnc_customHint", owner _requester]};
if (!STK_fobReady) exitWith {"Wait until the campaign has finished loading." call _reply};
if (!STK_fobSaveWritable || {!STK_fobSupportWritable}) exitWith {"FOB changes are disabled because the campaign FOB save could not be loaded." call _reply};
if (_requester != theBoss || {!alive _requester} || {side group _requester != teamPlayer} ||
    {_requester getVariable ["incapacitated", false]} || {lifeState _requester == "INCAPACITATED"}
) exitWith {"Only the conscious faction commander can purchase or cancel a FOB plan." call _reply};

if (_mode == "cancel") exitWith {
    if (STK_fobPlan isEqualTo []) exitWith {};
    if (STK_fobKitIssued && {!call STK_fnc_checkFobKit}) exitWith {};
    private _radius = getNumber (configFile >> "STK_Settings" >> "FOB" >> "DeploymentKit" >> "hqRadius");
    if (STK_fobKitPlacement isNotEqualTo [] && {
        !alive STK_fobKit || {!isNull attachedTo STK_fobKit} || {!isNull ropeAttachedTo STK_fobKit} || {isObjectHidden STK_fobKit} ||
        {getPosATL STK_fobKit # 2 > 1} || {STK_fobKit distance2D (markerPos "Synd_HQ") > _radius}
    }) exitWith {"Return the intact deployment crate to HQ and unload it before canceling." call _reply};
    STK_fobPlan params ["", "", "_money", "_hr"];
    if (_money >= 0 && {resourcesIsChanging}) exitWith {"Faction resources are updating. Try cancelling again in a moment." call _reply};
    STK_fobPlan = [];
    if (_money >= 0) then {
        [_hr, _money] call A3A_fnc_resourcesFIA;
        STK_paidFobPackage = [];
    };
    call STK_fnc_removeFobKit;
    ["CANCELED"] call STK_fnc_publishFobPlan;
    private _message = ["FOB site cancelled. Select a new site using your existing credit.", "FOB site cancelled and the purchase refunded."] select (_money >= 0);
    _message call _reply;
};
if (_mode != "plan" || {!(_package in ["standard", "fortified"])}) exitWith {};
private _fortifiedLevel = getNumber (configFile >> "STK_Settings" >> "FOB" >> "fortifiedMinWarLevel");
if (_package == "fortified" && {tierWar < _fortifiedLevel}) exitWith {
    format ["A fortified FOB requires War Level %1. No resources were charged.", _fortifiedLevel] call _reply;
};
if (STK_fobPlan isNotEqualTo []) exitWith {"A FOB site is already marked. Deliver its deployment crate, or return it to HQ and cancel the plan." call _reply};
if (STK_paidFobPackage isNotEqualTo [] && {_package != STK_paidFobPackage # 0}) exitWith {
    format ["A %1 FOB is already paid for. Select that package to use the credit.", STK_paidFobPackage # 0] call _reply;
};
private _limit = call STK_fnc_fobLimit;
if ({(_x # 3) == "active"} count STK_fobs >= _limit) exitWith {
    format ["War Level %1 allows %2 active FOBs. Disband one or raise War Level to establish another.", tierWar, _limit] call _reply;
};

private _east = _click param [0, -1, [0]];
private _north = _click param [1, -1, [0]];
if (!(finite _east) || {!(finite _north)} || {_east < 0} || {_north < 0} || {_east >= worldSize} || {_north >= worldSize}) exitWith {
    "Select a FOB site within the map boundaries." call _reply;
};
private _position = [_east, _north, 0];
private _direction = (getDir _requester) mod 360;
private _record = [_position, _direction] call STK_fnc_fobPlannedRecord;
if !([STK_FOB_SAVE_VERSION, [_record]] call STK_fnc_isValidFobSave) exitWith {"The FOB settings are invalid. No resources were charged." call _reply};
private _denial = [_record] call STK_fnc_validateFobPlacement;
if (_denial != "") exitWith {_denial call _reply};

private _paid = STK_paidFobPackage isNotEqualTo [];
private _purchase = if (_paid) then {+STK_paidFobPackage} else {[_package, "", ""]};
if (!_paid && {_package == "fortified"}) then {
    {
        private _options = (A3A_faction_reb getOrDefault [_x, []]) select {_x isEqualType "" && {_x isKindOf "StaticWeapon"}};
        _purchase set [_forEachIndex + 1, _options param [0, ""]];
    } forEach ["staticAA", "staticAT"];
};
if (_package == "fortified" && {!((_purchase # 1) isKindOf "StaticWeapon") || {!((_purchase # 2) isKindOf "StaticWeapon")}}) exitWith {
    "Compatible static AA and AT are required for the fortified FOB." call _reply;
};
([_package] call STK_fnc_fobEstablishCost) params ["_money", "_hr"];
if (_money < 0 || {_hr < 0} || {floor _money != _money} || {floor _hr != _hr}) exitWith {"FOB costs are misconfigured." call _reply};
if (!_paid && {resourcesIsChanging}) exitWith {"Faction resources are updating. Try again in a moment." call _reply};
if (!_paid && {(server getVariable ["resourcesFIA", 0]) < _money || {(server getVariable ["hr", 0]) < _hr}}) exitWith {
    format ["This FOB requires %1 faction resources and %2 HR. No site was established.", _money, _hr] call _reply;
};

if (!call STK_fnc_spawnFobKit) exitWith {"No clear ground to spawn the deployment crate at HQ. No resources were charged." call _reply};
if (!_paid) then {[-_hr, -_money] call A3A_fnc_resourcesFIA};
STK_paidFobPackage = _purchase;
STK_fobPlan = [_position, _direction] + ([[_money, _hr], [-1, -1]] select _paid);
STK_fobBuildRetryAt = 0;
[] call STK_fnc_publishFobPlan;
format ["FOB site marked at grid %1. Pick up the deployment crate at HQ (grid %2). Any rebel can deliver and unload it to build the FOB.", mapGridPosition _position, mapGridPosition STK_fobKit] call _reply;
