private _state = missionNamespace getVariable ["STK_fobClientState", [[], []]];
private _eligible = "alive _target && {alive _this} && {side group _this == teamPlayer} && {isNull objectParent _this} && {!(_this getVariable ['incapacitated', false])}";
private _service = _eligible + " && {[_this, _target getVariable ['STK_fobId', '-']] call STK_fnc_isAtFob}";
private _canCarryAsset = _eligible + " && {_this == theBoss} && {isNull attachedTo _target} && {!(call A3A_fnc_isCarrying)}";

{
    _x params ["_ref", "", "_role"];
    private _object = if (_ref isEqualType "") then {objectFromNetId _ref} else {_ref};
    if (isNull _object || {_object getVariable ["STK_actionsInstalled", false]}) then {continue};
    _object setVariable ["STK_actionsInstalled", true];
    switch (_role) do {
        case "deployment kit": {
            _object addAction ["Carry FOB Deployment Crate", A3A_fnc_carryItem, nil, 2, true, true, "", _eligible + " && {isNull attachedTo _target} && {isNull ropeAttachedTo _target} && {!(call A3A_fnc_isCarrying)}", 5];
        };
        case "flag": {
            _object addAction ["Fast Travel", {
                ["", objNull, true] spawn A3A_fnc_fastTravelRadio;
            }, nil, 2, true, true, "", _service, 5];
            _object addAction ["Travel to Rally Point", {
                [] spawn SCRT_fnc_rally_travelToRallyPoint;
            }, nil, 2, true, true, "", _service + " && {missionNamespace getVariable ['isRallyPointPlaced', false]}", 5];
            _object addAction ["Buy Static Weapons", STK_fnc_openFobStaticShop, nil, 2, true, true, "", _service, 5];
            _object addAction ["FOB Garrison", {
                [(_this # 0) getVariable ["STK_fobId", ""]] call STK_fnc_openFobGarrison;
            }, nil, 2, true, true, "", _service + " && {_this == theBoss}", 5];
            _object addAction ["Station Nearby Squad AI", {
                [_this # 1, (_this # 0) getVariable ["STK_fobId", ""], "transfer"] remoteExecCall ["STK_fnc_fobGarrisonRequest", 2];
            }, nil, 2, true, true, "", _service + " && {_this == theBoss}", 5];
            _object addAction ["Fast Travel to Central HQ", {
                ["Synd_HQ", objNull, true] spawn A3A_fnc_fastTravelRadio;
            }, nil, 2, true, true, "", _service, 5];
        };
        case "arsenal": {
            _object addAction [localize "STR_A3_Arsenal", jn_fnc_arsenal_handleAction, nil, 2, true, true, "", _service + " && {isNull attachedTo _target} && {[_target, _target getVariable ['STK_fobId', '-']] call STK_fnc_isAtFob}", 5];
            _object addAction [localize "STR_antistasi_actions_move_this_asset", A3A_fnc_carryItem, nil, 0, false, true, "", _canCarryAsset, 4];
        };


        case "support": {
            _object addAction ["Carry Mission Table", A3A_fnc_carryItem, nil, 2, true, true, "", _service + " && {_this == theBoss} && {isNull attachedTo _target} && {!(call A3A_fnc_isCarrying)}", 4];
        };
        case "laptop": {
            _object addAction ["Contact Petros for Missions", {[_this # 0, _this # 1] call STK_fnc_openFobMissionMenu}, nil, 2, true, true, "", _service + " && {([_this] call A3A_fnc_isMember) || {_this == theBoss}}", 5];
        };
    };
} forEach ((_state # 1) + (missionNamespace getVariable ["STK_fobKitActions", []]));
