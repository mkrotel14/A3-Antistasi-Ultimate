if (!isServer || {!isRemoteExecuted} || {isRemoteExecutedJIP} || {canSuspend}) exitWith {};
params [["_buyer", objNull, [objNull]], ["_flag", objNull, [objNull]], ["_class", "", [""]], ["_quotedPrice", -1, [0]]];
if (!isPlayer _buyer || {owner _buyer != remoteExecutedOwner}) exitWith {};
private _reply = {["FOB Static Weapons", _this] remoteExecCall ["A3A_fnc_customHint", owner _buyer]};
if (!STK_fobReady || {!STK_fobSaveWritable} || {!STK_fobSupportWritable}) exitWith {"FOB purchases are unavailable until FOB data loads correctly." call _reply};
if (!alive _buyer || {side group _buyer != teamPlayer} || {!isNull objectParent _buyer} || {
    _buyer getVariable ["owner", _buyer] != _buyer || {_buyer getVariable ["incapacitated", false]} || {lifeState _buyer == "INCAPACITATED"}
}) exitWith {"Buy from the flag on foot as a conscious rebel player." call _reply};

private _id = _flag getVariable ["STK_fobId", ""];
private _objects = STK_fobObjects getOrDefault [_id, []];
if (!alive _flag || {(_objects param [1, objNull]) != _flag} || {!([_buyer, _id] call STK_fnc_isAtFob)} || {_buyer distance _flag > 5}) exitWith {
    "Return to the flag at an active FOB." call _reply;
};
if ([getPosATL _flag] call A3A_fnc_enemyNearCheck) exitWith {"Hostiles are too close to the flag." call _reply};

private _catalog = call STK_fnc_fobStaticCatalog;
private _entry = _catalog findIf {(_x # 0) == _class};
if (_entry < 0) exitWith {"That static weapon is not available from your faction at this War Level." call _reply};
private _price = _catalog # _entry # 1;
if (_price != _quotedPrice) exitWith {"The price changed. Reopen the shop to see the current price." call _reply};
private _factionPays = _buyer == theBoss && {(server getVariable ["resourcesFIA", 0]) >= _price};
if (_factionPays && {resourcesIsChanging}) exitWith {"Faction funds are updating. Try again in a moment." call _reply};
if (!_factionPays && {(_buyer getVariable ["moneyX", 0]) < _price}) exitWith {"You don't have enough money to buy this static weapon." call _reply};

private _bearing = (_objects # 0) getDir _flag;
private _position = [];
{
    private _seed = _flag getPos [12, _bearing + _x];
    private _candidate = _seed findEmptyPosition [0, 5, _class];
    if (_candidate isEqualTo [] || {surfaceIsWater _candidate} || {surfaceNormal _candidate # 2 < 0.9} || {
        !([_candidate, _id] call STK_fnc_isAtFob) || {[_candidate] call A3A_fnc_enemyNearCheck}
    }) then {continue};
    _position = _candidate;
    break;
} forEach [0, 45, -45, 90, -90];
if (_position isEqualTo []) exitWith {"No safe ground near the flag. Clear some space and try again. Nothing was charged." call _reply};
_position set [2, 0];

private _weapon = createVehicle [_class, _position, [], 0, "CAN_COLLIDE"];
if (isNull _weapon) exitWith {"The weapon could not be created. Nothing was charged." call _reply};
_weapon setDir _bearing;
_weapon setVectorUp surfaceNormal _position;
_weapon setPosATL _position;
if (_factionPays) then {
    [0, -_price] call A3A_fnc_resourcesFIA;
} else {
    [-_price, _buyer] call A3A_fnc_addMoneyPlayer;
    _weapon setVariable ["ownerX", getPlayerUID _buyer, true];
};
[_weapon] call A3A_fnc_addToStaticsToSave;
[_weapon, teamPlayer] call A3A_fnc_AIVEHinit;
format ["%1 is ready near the flag. Paid %2%3 from %4.", getText (configOf _weapon >> "displayName"), _price, A3A_faction_civ get "currencySymbol", ["personal funds", "faction funds"] select _factionPays] call _reply;
