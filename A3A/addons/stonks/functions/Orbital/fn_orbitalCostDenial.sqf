params ["_costs"];
_costs params ["_support", "_airstrike", "_hr", "_resources"];
if (_costs findIf {_x < 0 || {floor _x != _x}} != -1) exitWith {"The orbital support costs are misconfigured."};
if (missionNamespace getVariable ["supportCooldown", false]) exitWith {"Another commander support is already in progress."};
if (missionNamespace getVariable ["resourcesIsChanging", false]) exitWith {"Faction resources are updating. Try again shortly."};
if (supportPoints < _support || {bombRuns < _airstrike} || {(server getVariable ["hr", 0]) < _hr} || {(server getVariable ["resourcesFIA", 0]) < _resources}) exitWith {
    format ["Orbital Drop requires %1 support point, %2 airstrike point, %3 HR and %4 faction money.", _support, _airstrike, _hr, _resources]
};
""
