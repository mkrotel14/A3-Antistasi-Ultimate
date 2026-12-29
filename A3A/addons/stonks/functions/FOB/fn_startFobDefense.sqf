// Server-local entry point. The automatic check handles cadence and War Level.
if (!isServer || {isRemoteExecuted} || {!STK_fobReady} || {!STK_fobSaveWritable} || {!STK_fobSupportWritable}) exitWith {false};
params [["_id", "", [""]]];
if (_id == "" || {STK_fobDefenseActive != ""}) exitWith {false};

private _settings = configFile >> "STK_Settings" >> "FOB" >> "Raids";
if (getNumber (_settings >> "enabled") <= 0) exitWith {false};
private _index = STK_fobs findIf {(_x # 0) == _id && {(_x # 3) == "active"}};
if (_index < 0) exitWith {false};
private _position = STK_fobs # _index # 1;
private _core = (STK_fobObjects getOrDefault [_id, [objNull]]) # 0;
if (!alive _core) exitWith {false};

private _range = getNumber (_settings >> "enemySiteRange");
private _sites = (outposts + milbases + airportsX - destroyedSites) select {
    private _side = sidesX getVariable [_x, sideUnknown];
    _side in [Occupants, Invaders] && {teamPlayer getFriend _side < 0.6} && {markerShape _x != ""} && {
        markerPos _x distance2D _position < _range && {[_x, _position] call A3A_fnc_arePositionsConnected}
    }
};
if (_sites isEqualTo []) exitWith {false};
private _site = [_sites, _position] call BIS_fnc_nearestPosition;
private _side = sidesX getVariable _site;

private _started = false;
isNil {
    if (STK_fobDefenseActive == "" && {alive _core} && {((STK_fobObjects getOrDefault [_id, [objNull]]) # 0) == _core}) then {
        STK_fobDefenseActive = _id;
        STK_fobDefenseNextAt = time + getNumber (_settings >> "cooldown");
        STK_fobDefenseSerial = STK_fobDefenseSerial + 1;
        private _task = format ["STK_DEF_FOB_%1_%2", _id, STK_fobDefenseSerial];
        [_task, _id, _core, _site, _side, _settings] spawn STK_fnc_runFobDefense;
        _started = true;
    };
};
_started
