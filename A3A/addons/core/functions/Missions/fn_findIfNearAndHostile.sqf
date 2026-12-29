/*
    Author:
        Wersal, MaxxLite
    
    Description:
        Finds the closest enemy controled zone/s to a selected refrance unit/object.
        if "_createList" is set to "true" func will return a list of the closest enemy markers from closest.
        if "_createList" is set to "false" func will return the nearst enemy marker.
    
    Params:
        _markers <Array> <Default: []>
        _unit <Unit/Object or position array> <Default: ObjNull>
        _createList <Bool> <Default: true>
    
    Usage:
        [_markers, _unit, true] call A3A_fnc_findIfNearAndHostile;
    
    Return:
        The closest enemy controlled marker/s depends if true or false
*/

params [  
    ["_markers", []],
    ["_unit", objNull],
    ["_createList", true]
];

private _explicitPos = _unit isEqualType [];
private _referencePos = if (_explicitPos) then {_unit} else {getPosWorld _unit};
private _rangeCentre = if (_explicitPos) then {_referencePos} else {
	getMarkerPos ([allMapMarkers, _referencePos] call BIS_fnc_nearestPosition)
};
_markers = _markers select {
    private _side = sidesX getVariable [_x, sideUnknown];
    (getMarkerPos _x distance2D _rangeCentre < distanceMission) && {_side != teamPlayer} && {
        !_explicitPos || {_side != sideUnknown && {!(_x in destroyedSites)} && {markerShape _x != ""}}
    }
};
_markers = [_markers,[],{_referencePos distanceSqr getMarkerPos _x},"ASCEND"] call BIS_fnc_sortBy;

if (!_createList && {_markers isNotEqualTo []}) exitWith {
	_markers select 0;
};

_markers
