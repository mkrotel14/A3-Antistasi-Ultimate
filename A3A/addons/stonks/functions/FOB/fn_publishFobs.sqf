if (!isServer) exitWith {};

private _sites = [];
private _actions = [];

private _networkRef = {if (isMultiplayer) then {netId _this} else {_this}};

{
    _x params ["_id", "_position", "", "_state", "_radius"];
    private _objects = STK_fobObjects getOrDefault [_id, []];
    if (_state != "active" || {_objects isEqualTo []} || {!alive (_objects # 0)}) then {continue};
    _sites pushBack [_id, _position, _radius];

    {
        private _role = _x getVariable ["STK_fobRole", ""];
        if (_role in ["flag", "arsenal", "laptop", "support"]) then {
            _actions pushBack [_x call _networkRef, _id, _role];
        };
    } forEach _objects;

} forEach STK_fobs;
missionNamespace setVariable ["STK_fobClientState", [_sites, _actions], true];


call STK_fnc_publishFobTravelMarkers;
