// addAction callback: [target laptop, caller].
params ["_laptop", "_caller"];
if (!hasInterface || {isRemoteExecuted} || {_caller != player}) exitWith {};
private _fail = {
    diag_log format ["[STK] FOB mission menu: %1", _this];
    ["FOB Missions", _this] call A3A_fnc_customHint;
};
if (!alive _laptop) exitWith {"The FOB laptop is no longer available." call _fail};

// The array form returns the display; the string form used at HQ returns a bool.
disableSerialization;
private _display = createDialog ["missionMenu", true];
if (isNull _display) exitWith {"Could not open the FOB mission menu." call _fail};
_display setVariable ["STK_fobMissionLaptop", _laptop];
private _buttons = [101, 102, 103, 104, 105, 106, 107, 108] apply {_display displayCtrl _x};
if (_buttons findIf {isNull _x} != -1) exitWith {
    _display closeDisplay 0;
    "The FOB mission buttons are missing. Check that the Stonks and SCRT addons are from the same build." call _fail;
};
{
    // Override the native action only on this display instance; HQ keeps its config actions.
    private _button = _buttons # _forEachIndex;
    _button buttonSetAction "";
    _button setVariable ["STK_fobMissionType", _x];
    _button ctrlAddEventHandler ["ButtonClick", {
        params ["_button"];
        private _dialog = ctrlParent _button;
        private _laptop = _dialog getVariable ["STK_fobMissionLaptop", objNull];
        private _type = _button getVariable ["STK_fobMissionType", ""];
        _dialog closeDisplay 0;
        if (!alive _laptop) exitWith {["FOB Missions", "The FOB laptop is no longer available."] call A3A_fnc_customHint};
        diag_log format ["[STK] FOB mission click: %1", _type];
        [_type, player, _laptop] remoteExecCall ["STK_fnc_requestFobMission", 2];
    }];
} forEach ["AS", "CONVOY", "DES", "LOG", "RES", "CON", "SUPP", "RAN"];
