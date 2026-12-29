if (!isServer) exitWith {};
private _kit = STK_fobKit;
STK_fobKit = objNull;
STK_fobKitIssued = false;
STK_fobKitPlacement = [];
STK_fobKitThreatAt = -1;
if (isNull _kit) exitWith {};
private _carrier = attachedTo _kit;
if (alive _carrier && {_kit in (_carrier getVariable ["ace_cargo_loaded", []])} && {!isNil "ace_cargo_fnc_removeCargoItem"}) exitWith {
    [_kit, _carrier] call ace_cargo_fnc_removeCargoItem;
};
deleteVehicle _kit;
