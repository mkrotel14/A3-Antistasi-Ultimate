params ["_unit"];
isPlayer _unit && {side group _unit == teamPlayer} && {isNull objectParent _unit} && {attachedObjects _unit isEqualTo []} &&
{[_unit] call A3A_fnc_canFight} && {lifeState _unit != "INCAPACITATED"} &&
{!(_unit getVariable ["ACE_isUnconscious", false])} && {_unit getVariable ["owner", _unit] == _unit} &&
{_unit distance2D getMarkerPos "Synd_HQ" <= getNumber (configFile >> "STK_Settings" >> "Orbital" >> "stagingRadius")}
