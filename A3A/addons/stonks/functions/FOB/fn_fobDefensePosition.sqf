// The outer ring leaves the core and the inner service props clear.
params ["_record", ["_slot", -1, [0]]];
if (_slot < 0 || {_slot > 5} || {_slot != floor _slot}) exitWith {[]};
_record params ["", "_centre", "_heading"];

([[20, 35], [20, 155], [20, 205], [20, 285], [23, 100], [23, 335]] # _slot) params ["_distance", "_bearing"];
private _position = _centre getPos [_distance, _heading + _bearing];
_position set [2, 0];
_position
