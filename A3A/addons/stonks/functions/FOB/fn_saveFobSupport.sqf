if (!isServer) exitWith {};
params ["_plugins"];
if (!STK_fobSupportWritable) exitWith {_plugins set ["STK_fobSupport", STK_opaqueFobSupport]};

if (STK_fobReady && {STK_fobSaveWritable}) then {call STK_fnc_checkFobKit};

private _rows = [];
private _emplacements = [];
{
    _x params ["_id", "_centre", "", "_state", "_radius"];
    if (_state != "active") then {continue};
    private _roster = STK_fobGarrisons getOrDefault [_id, []];
    if (_id in (missionNamespace getVariable ["A3A_externalGarrisonLocations", []])) then {
        _roster = garrison getVariable [_id, _roster];
    };
    _rows pushBack [_id, +_roster];
    private _placements = STK_fobEmplacements getOrDefault [_id, createHashMap];
    private _weapons = STK_fobWeapons getOrDefault [_id, createHashMap];
    private _slots = [];
    {
        private _slot = _x;
        private _placement = _placements get _slot;
        if (_slot in _weapons) then {
            private _weapon = _weapons get _slot;
            if (!alive _weapon) then {continue};
            private _pos = getPosATL _weapon;
            if (isNull attachedTo _weapon && {isNull ropeAttachedTo _weapon} && {vectorMagnitude velocity _weapon < 0.5} &&
                {_pos distance2D _centre <= _radius} && {!surfaceIsWater _pos} && {abs (_pos # 2) <= 1}) then {
                _placement = [typeOf _weapon, _pos, (getDir _weapon) mod 360];
                _placements set [_slot, _placement];
            };
        };
        _slots pushBack [_slot, +_placement];
    } forEach (keys _placements);
    if (_slots isNotEqualTo []) then {_emplacements pushBack [_id, _slots]};
} forEach STK_fobs;
private _version = [5, 3] select (_rows isEqualTo [] && {STK_fobKitPlacement isEqualTo []});
private _data = [_version, +STK_paidFobPackage, _rows, +STK_fobPlan, _emplacements];
if (_version == 5) then {_data pushBack (+STK_fobKitPlacement)};
_plugins set ["STK_fobSupport", _data];
