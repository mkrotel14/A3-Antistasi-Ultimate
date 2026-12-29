// Server-local hook. Only the authenticated mission endpoint supplies a request context.
params ["_request", ["_pickupSpec", []]];
(_request call STK_fnc_validateFobMissionOrigin) params ["_fob", "_reason"];
if (_reason != "") exitWith {[[], "", [], _reason]};
_fob params ["_id", "_origin"];
private _name = markerText _id;
if (_name == "") then {_name = _id};
if (_pickupSpec isEqualTo []) exitWith {[_origin, _name, [], ""]};

_pickupSpec params ["_destination", "_class"];
if (!(_destination in citiesX) || {_destination in destroyedSites} || {getMarkerPos _destination distance2D _origin >= distanceMission}) exitWith {
    [[], "", [], "The destination is no longer eligible for a Supply Run from this FOB."]
};
private _pickup = [_fob, _class] call STK_fnc_findFobMissionCratePosition;
if (_pickup isEqualTo []) exitWith {
    [[], "", [], "No clear, dry ground for the supply crate inside this FOB. Clear some space and try again."]
};
[_origin, _name, _pickup, ""]
