private _isFob = outpostType in ["STK_FOB_STANDARD", "STK_FOB_FORTIFIED"];
if (_isFob) then {
    [] call SCRT_fnc_ui_setOutpostCost;
};

private _fortifiedLevel = getNumber (configFile >> "STK_Settings" >> "FOB" >> "fortifiedMinWarLevel");
if (outpostType == "STK_FOB_FORTIFIED" && {tierWar < _fortifiedLevel}) exitWith {
    ["Establish Outpost", format ["A fortified FOB requires War Level %1.", _fortifiedLevel]] call SCRT_fnc_misc_deniedHint;
};

private _moneyCost = outpostCost select 0;
private _hrCost = outpostCost select 1;

private _resourcesFIA = server getVariable "resourcesFIA";
private _hrFIA = server getVariable "hr";

if ((_resourcesFIA < _moneyCost) or {_hrFIA < _hrCost}) exitWith {
	[
        localize "STR_notifiers_fail_type",
        localize "STR_notifiers_trader_establish_outpost_header",  
        parseText format [localize "STR_notifiers_establish_outpost_not_enough", _hrCost, _moneyCost, A3A_faction_civ get "currencySymbol"], 
        15
    ] spawn SCRT_fnc_ui_showMessage;
};

if (!_isFob && {"outpostTask" in A3A_activeTasks}) exitWith {
    [
        localize "STR_notifiers_fail_type",
        localize "STR_notifiers_trader_establish_outpost_header",  
        parseText (localize "STR_notifiers_establish_outpost_only_one"), 
        15
    ] spawn SCRT_fnc_ui_showMessage;
};

if (!_isFob && {!([player] call A3A_fnc_hasRadio)}) exitWith {
    [
        localize "STR_notifiers_fail_type",
        localize "STR_notifiers_trader_establish_outpost_header",  
        parseText (localize "STR_notifiers_establish_need_radio"), 
        15
    ] spawn SCRT_fnc_ui_showMessage;
};

if (outpostType in ["ROADBLOCK", "HMG"] && {tierWar < 3}) exitWith {
    [
        localize "STR_notifiers_fail_type",
        localize "STR_notifiers_trader_establish_outpost_header",  
        parseText (localize "STR_notifiers_establish_wl3"), 
        15
    ] spawn SCRT_fnc_ui_showMessage;
};

if (outpostType in ["AA", "AT"] && {tierWar < 4}) exitWith {
    [
        localize "STR_notifiers_fail_type",
        localize "STR_notifiers_trader_establish_outpost_header",  
        parseText (localize "STR_notifiers_establish_wl4"), 
        15
    ] spawn SCRT_fnc_ui_showMessage;
};

["disbandGarrison", "onMapSingleClick"] call BIS_fnc_removeStackedEventHandler;
["establishOutpost", "onMapSingleClick"] call BIS_fnc_removeStackedEventHandler;
["minefieldMap", "onMapSingleClick"] call BIS_fnc_removeStackedEventHandler;
["recruitGarrison", "onMapSingleClick"] call BIS_fnc_removeStackedEventHandler;
["ADD"] call SCRT_fnc_ui_establishOutpostEventHandler;

[
    localize "STR_notifiers_info_type",
    localize "STR_notifiers_trader_establish_outpost_header",  
    parseText (if (_isFob) then {"Click a location to buy a deployment crate at HQ and mark the FOB site. Any rebel can deliver and unload the crate to build the FOB."} else {localize "STR_notifiers_establish_success"}),
    60
] spawn SCRT_fnc_ui_showMessage;
