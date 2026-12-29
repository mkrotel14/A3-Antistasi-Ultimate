if (!hasInterface) exitWith {};
params [["_id", "", [""]]];
if (player != theBoss || {!alive player} || {side group player != teamPlayer} ||
    {player getVariable ["incapacitated", false]} || {lifeState player == "INCAPACITATED"}
) exitWith {["FOB Garrison", "Only the conscious faction commander can manage the garrison."] call A3A_fnc_customHint};

private _sites = (missionNamespace getVariable ["STK_fobClientState", [[], []]]) # 0;
if (_sites findIf {(_x # 0) == _id} == -1) exitWith {
    ["FOB Garrison", "This FOB is no longer active."] call A3A_fnc_customHint;
};
if (isNil "A3A_ultimate_garrison_manager_fnc_openManager") exitWith {
    ["FOB Garrison", "The Ultimate garrison manager is unavailable."] call A3A_fnc_customHint;
};

[_id, true] call A3A_ultimate_garrison_manager_fnc_openManager;
