params ["_mode"];

if(_mode == "ADD") then {
    [
        "disbandGarrison",
        "onMapSingleClick",
        {
            playSound "readoutClick";

            private _site = [markersX, _pos] call BIS_fnc_nearestPosition;
            private _positionX = getMarkerPos _site;
            private _siteDistance = _positionX distance _pos;

            private _fobId = "";
            if (!isNil "A3A_ultimate_garrison_manager_fnc_STK_requestFobAction") then {
                private _fobDistance = _siteDistance;
                private _sites = (missionNamespace getVariable ["STK_fobClientState", [[], []]]) # 0;
                {
                    _x params ["_id", "_position"];
                    private _distance = _position distance _pos;
                    if (_distance <= 50 && {_distance < _fobDistance}) then {
                        _fobId = _id;
                        _fobDistance = _distance;
                    };
                } forEach _sites;
            };
            if (_fobId != "") exitWith {
                [_fobId, "disband", findDisplay 12] spawn A3A_ultimate_garrison_manager_fnc_STK_requestFobAction;
            };

            if (_siteDistance > 50) exitWith {
                [
                    localize "STR_notifiers_fail_type",
                    localize "STR_notifiers_disband_header",  
                    parseText (localize "STR_notifiers_disband_click"), 
                    30
                ] spawn SCRT_fnc_ui_showMessage;
            };

            private _side = sidesX getVariable [_site, sideUnknown];
            if (_side != teamPlayer) exitWith {
                [
                    localize "STR_notifiers_fail_type",
                    localize "STR_notifiers_disband_header",  
                    parseText format [localize "STR_notifiers_disband_not_belong", A3A_faction_reb get "name"], 
                    30
                ] spawn SCRT_fnc_ui_showMessage;
            };

            if ([_positionX] call A3A_fnc_enemyNearCheck) exitWith {
                [
                    localize "STR_notifiers_fail_type",
                    localize "STR_notifiers_disband_header",  
                    parseText (localize "STR_notifiers_disband_enemies_nearby"), 
                    30
                ] spawn SCRT_fnc_ui_showMessage;
            };

            ["rem", _site] spawn A3A_fnc_garrisonDialog;
        },
        []
	] call BIS_fnc_addStackedEventHandler;
} else {
    ["disbandGarrison", "onMapSingleClick"] call BIS_fnc_removeStackedEventHandler;
};
