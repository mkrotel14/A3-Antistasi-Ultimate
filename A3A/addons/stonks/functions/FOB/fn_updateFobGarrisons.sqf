if (!isServer || {!STK_fobReady} || {!STK_fobSupportWritable}) exitWith {};
private _players = allPlayers select {alive _x && {side group _x == teamPlayer}};
{
    _x params ["_id", "_centre", "", "_state", "_radius"];
    if (_state != "active" || {!(alive ((STK_fobObjects getOrDefault [_id, [objNull]]) # 0))}) then {continue};
    private _needed = (garrison getVariable [_id, []]) isNotEqualTo [] && {
        STK_fobDefenseActive == _id || {_players findIf {_x distance2D _centre < distanceSPWN} != -1}
    };
    if (_id in STK_fobGarrisonRefresh && {!_needed || {STK_fobDefenseActive != _id && {!([_centre] call A3A_fnc_enemyNearCheck)}}}) then {
        STK_fobGarrisonRefresh deleteAt (STK_fobGarrisonRefresh find _id);
        spawner setVariable [_id, 2];
    };
    if (!_needed) then {spawner setVariable [_id, 2]; continue};
    if (!scriptDone (STK_fobGarrisonScripts getOrDefault [_id, scriptNull])) then {continue};
    private _flag = (STK_fobObjects get _id) # 1;
    private _spawn = getPosATL _flag;
    _spawn = _spawn getPos [4, _centre getDir _spawn];
    private _weapons = values (STK_fobWeapons getOrDefault [_id, createHashMap]);
    spawner setVariable [_id, 0];
    STK_fobGarrisonScripts set [_id, [_id, [_radius, _spawn, _weapons]] spawn A3A_fnc_createSDKgarrisons];
} forEach STK_fobs;
