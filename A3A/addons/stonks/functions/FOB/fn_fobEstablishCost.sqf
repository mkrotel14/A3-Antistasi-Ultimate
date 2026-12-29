params ["_package"];
private _paidType = if (isServer) then {STK_paidFobPackage param [0, ""]} else {
    missionNamespace getVariable ["STK_fobPaidType", ""]
};
if (_package == _paidType) exitWith {[0, 0]};

private _settings = configFile >> "STK_Settings" >> "FOB";
private _money = getNumber (_settings >> "resourceCost");
private _hr = getNumber (_settings >> "hrCost");
if (_package == "fortified") then {
    private _defenses = _settings >> "Defenses";
    _money = _money + getNumber (_defenses >> "aaCost") + getNumber (_defenses >> "atCost");
};
[_money, _hr]
