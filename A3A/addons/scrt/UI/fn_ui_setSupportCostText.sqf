#include "..\UILayouts\ids.inc"
#include "..\script_component.hpp"

disableSerialization;

private _display = findDisplay A3A_IDD_COMMANDER_MENU;

if (str (_display) == "no display") exitWith {};

private _costTextBox = _display displayCtrl A3A_IDC_COMMANDER_MENU_SUPPORT_COSTS_TEXT;
private _comboBox = _display displayCtrl A3A_IDC_COMMANDER_MENU_SUPPORT_TYPE_COMBOBOX;
private _index = lbCurSel _comboBox;
private _supportType =  lbData [A3A_IDC_COMMANDER_MENU_SUPPORT_TYPE_COMBOBOX, _index];

supportType = _supportType;

_costTextBox ctrlSetTooltip "";
switch (supportType) do {
    case ("STK_ORBITAL"): {
        private _orbital = configFile >> "STK_Settings" >> "Orbital";
        private _supportCost = getNumber (_orbital >> "supportCost");
        private _airstrikeCost = getNumber (_orbital >> "airstrikeCost");
        private _hrCost = getNumber (_orbital >> "hrCost");
        private _resourceCost = getNumber (_orbital >> "resourceCost");
        _costTextBox ctrlSetText format ["Cost: %1 SP, %2 AS, %3 HR, %4 resources", _supportCost, _airstrikeCost, _hrCost, _resourceCost];
        _costTextBox ctrlSetTooltip format ["Support points: %1%5Airstrike points: %2%5HR: %3%5Resources: %4", _supportCost, _airstrikeCost, _hrCost, _resourceCost, toString [10]];
    };
    case ("SUPPLY");
    case ("SMOKE");
    case ("FLARE");
    case ("RECON"): {
        _costTextBox ctrlSetText format [localize "STR_commander_menu_abilities_cost_support_point", 1];
    };
    case ("VEH_AIRDROP"): {
        _costTextBox ctrlSetText format [localize "STR_commander_menu_abilities_cost_support_point_and_money", 1, 200, A3A_faction_civ get "currencySymbol"];
    };
    case ("NAPALM");
    case ("HE");
    case ("CLUSTER");
    case ("CHEMICAL"): {
        _costTextBox ctrlSetText localize "STR_commander_menu_abilities_cost_airstrike";
    };
    case ("PARADROP"): {
        _costTextBox ctrlSetText format [localize "STR_commander_menu_abilities_cost_support_point_and_money", 1, 500, A3A_faction_civ get "currencySymbol"];
    };
    case ("LOOTHELI"): {
        _costTextBox ctrlSetText format [localize "STR_commander_menu_abilities_cost_support_point_and_money", 1, 2000, A3A_faction_civ get "currencySymbol"];
    };
    default {
        _costTextBox ctrlSetText format [localize "STR_commander_menu_abilities_cost_support_point", 1];
    };
};

if (!isNil "forbiddenParadropZones") then {
    forbiddenParadropZones apply { deleteMarkerLocal _x };
};
forbiddenParadropZones = [];

if (supportType == "PARADROP") then {
    private _markersX = markersX select {sidesX getVariable [_x,sideUnknown] != teamPlayer};
    _markersX = (_markersX - controlsX) select {!([_x] call A3U_fnc_isMarkerHidden)};

    {
        private _localMarker = createMarkerLocal [format ["%1forbiddenzone", count forbiddenParadropZones], getMarkerPos _x];
        _localMarker setMarkerShapeLocal "ELLIPSE";
        _localMarker setMarkerSizeLocal [500,500];
        _localMarker setMarkerTypeLocal "hd_warning";
        _localMarker setMarkerColorLocal "ColorRed";
        _localMarker setMarkerBrushLocal "DiagGrid";
        forbiddenParadropZones pushBack _localMarker;
    } forEach _markersX;
};

if (supportType != "LOOTHELI" && {getMarkerColor "LootHeliAreaMarker" != ""}) then {
    deleteMarkerLocal "LootHeliAreaMarker";
};
