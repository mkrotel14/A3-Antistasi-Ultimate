#include "..\..\script_component.hpp"

// Version 1 stores only committed records. Pending kits and world objects are runtime state.
if !(_this isEqualType [] && {count _this == 2} && {_this isEqualTypeParams [0, []]}) exitWith {false};
_this params ["_version", "_records"];
if (_version != STK_FOB_SAVE_VERSION) exitWith {false};

private _ids = createHashMap;
private _invalidIndex = _records findIf {
    if !(_x isEqualType [] && {count _x == 7} && {_x isEqualTypeParams ["", [], 0, "", 0, 0, []]}) then {continueWith true};
    _x params ["_id", "_position", "_direction", "_state", "_serviceRadius", "_minimumSeparation", "_classes"];
    private _idKey = toLower _id;
    if (_idKey == "" || {_idKey in _ids}) then {continueWith true};
    if !(count _position == 3 && {_position isEqualTypeParams [0, 0, 0]} && {(_position findIf {!finite _x}) == -1}) then {continueWith true};
    if !(finite _direction && {_direction >= 0 && {_direction < 360}}) then {continueWith true};
    if !(_state in ["active", "destroyed", "disbanded"]) then {continueWith true};
    if !(finite _serviceRadius && {_serviceRadius > 0} && {finite _minimumSeparation} && {_minimumSeparation > 0}) then {continueWith true};
    if !(count _classes == 6 && {_classes isEqualTypeParams ["", "", "", "", "", ""]}) then {continueWith true};
    if ([0, 1, 2, 5] findIf {(_classes # _x) == ""} != -1) then {continueWith true};

    _ids set [_idKey, true];
    false
};
_invalidIndex == -1
