params ["_flag", "_caller"];
if (!hasInterface || {isRemoteExecuted} || {_caller != player} || {!alive _flag}) exitWith {};
private _catalog = call STK_fnc_fobStaticCatalog;
if (_catalog isEqualTo []) exitWith {
    ["FOB Static Weapons", "Your faction has no static weapons available at this War Level."] call A3A_fnc_customHint;
};

disableSerialization;
private _display = createDialog ["STK_FobStaticShop", true];
if (isNull _display) exitWith {};
_display setVariable ["STK_fobShopFlag", _flag];
private _list = _display displayCtrl 101;
private _currency = A3A_faction_civ get "currencySymbol";
{
    _x params ["_class", "_price"];
    private _cfg = configFile >> "CfgVehicles" >> _class;
    private _row = _list lbAdd format ["%1  —  %2%3", getText (_cfg >> "displayName"), _price, _currency];
    _list lbSetData [_row, _class];
    _list lbSetValue [_row, _price];
} forEach _catalog;
_list lbSetCurSel 0;

(_display displayCtrl 102) ctrlAddEventHandler ["ButtonClick", {
    params ["_button"];
    private _display = ctrlParent _button;
    private _list = _display displayCtrl 101;
    private _row = lbCurSel _list;
    if (_row < 0) exitWith {};
    private _flag = _display getVariable ["STK_fobShopFlag", objNull];
    [player, _flag, _list lbData _row, _list lbValue _row] remoteExecCall ["STK_fnc_buyFobStatic", 2];
    _display closeDisplay 1;
}];
