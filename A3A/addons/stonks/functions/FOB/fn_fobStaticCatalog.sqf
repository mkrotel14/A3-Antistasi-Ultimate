// Use the same faction catalogue, War Level rules and prices as the HQ shop.
private _catalog = [];
private _seen = createHashMap;
{
    _x params ["_class", "_price"];
    if (_class isEqualType "" && {_class isKindOf "StaticWeapon"} && {_price > 0} && {!(_class in _seen)}) then {
        _seen set [_class, true];
        _catalog pushBack [_class, _price];
    };
} forEach (["static"] call SCRT_fnc_ui_populateVehicleBox);
_catalog
