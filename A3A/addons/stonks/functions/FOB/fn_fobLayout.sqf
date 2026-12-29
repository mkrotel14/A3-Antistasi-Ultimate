// Fixed layout derived from the saved centre, heading and class list.
params ["_record"];
_record params ["", "_centre", "_heading", "", "", "", "_classes"];

private _pieces = [
    [0, 0, 8, "core"],
    [14, 0, 2, "flag"],
    [13, 70, 2, "arsenal"],

    [13, 240, 2, "support"],
    [13, 240, 2, "laptop"]
];
// The two reserved slots from older builds do not create objects.
private _spawnClasses = (_classes select [0, 3]) + ["Land_CampingTable_F", _classes # 5];
private _layout = [];
{
    (_pieces # _forEachIndex) params ["_distance", "_bearing", "_clearance", "_role"];
    private _pos = _centre getPos [_distance, _heading + _bearing];
    _pos set [2, 0];
    _layout pushBack [_x, _pos, _heading, _clearance, _role];
} forEach _spawnClasses;
_layout
