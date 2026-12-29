// Scheduled client travel. The route callback returns a denial message or an empty string.
params ["_traveller", "_subject", "_destination", "_seconds", "_timerKey", "_validateRoute"];

if (missionNamespace getVariable ["STK_travelInProgress", false]) exitWith {"Fast travel is already in progress."};
STK_travelInProgress = true;
disableUserInput true;
cutText [format [localize _timerKey, _seconds], "BLACK", 1];
for "_remaining" from _seconds to 1 step -1 do {
    cutText [format [localize _timerKey, _remaining], "BLACK", 0.0001];
    sleep 1;
};

private _denial = call {
    if (player != _traveller) exitWith {"Fast travel cancelled because your character changed."};
    ([_traveller] call STK_fnc_getTravelSubject) params ["_currentSubject", "_subjectDenial"];
    if (_subjectDenial != "") exitWith {_subjectDenial};
    if (_currentSubject != _subject) exitWith {"Fast travel cancelled because you changed vehicles."};

    private _routeDenial = call _validateRoute;
    if (_routeDenial != "") exitWith {_routeDenial};

    private _radius = [100, 50] select (_subject == _traveller);
    private _placement = _destination findEmptyPosition [1, _radius, typeOf _subject];
    if (_placement isEqualTo [] || {surfaceIsWater _placement}) exitWith {
        localize "STR_A3A_Dialogs_fast_travel_no_empty_position"
    };

    // Moving the vehicle itself keeps its whole crew in their existing seats.
    _subject setPosATL _placement;
    ""
};

disableUserInput false;
cutText ["", "BLACK IN", 0.1];
STK_travelInProgress = false;
_denial
