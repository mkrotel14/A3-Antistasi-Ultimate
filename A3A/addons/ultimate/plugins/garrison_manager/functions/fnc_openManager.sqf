#include "..\script_component.hpp"
/* ----------------------------------------------------------------------------
Function: A3A_ultimate_garrison_manager_fnc_openManager

Description:
    Open the advanced garrison manager dialog.

Parameters:

Optional:
    0: _location - optional location to preselect <STRING>
    1: _STK_isFob - open the selected Stonks FOB without loading strategic sites <BOOL>

Example:
    (begin example)
    [] call A3A_ultimate_garrison_manager_fnc_openManager;
    (end example)

Returns:
    Nothing

Environment:
    Client, Unscheduled

Author:
    UnseenKill/gor3Splatter
---------------------------------------------------------------------------- */
TRACE_1(QFUNC(openManager),_this);

_this spawn {
    params [["_location", "", [""]], ["_STK_isFob", false, [true]]];
    if (_STK_isFob && {!isNull (uiNamespace getVariable [QGVAR(display), displayNull])}) exitWith {};

    private _inUsePlayer = missionNamespace getVariable QGVAR(agmInUse);

    private _canOpen = try {
        // Nobody's using AGM and we're the boss
        if (isNil "_inUsePlayer" && player isEqualTo theBoss) exitWith { true };
        // Nobody's using AGM but we're not the boss
        if (isNil "_inUsePlayer" && player isNotEqualTo theBoss) throw LLSTRING(Launcher_NotTheBoss_Message);

        LOG_1("garrison manager in use by ""%1""",_inUsePlayer);

        // Check if we're server admin and can kick the current AGM user out of the UI
        private _canKick = [] call BIS_fnc_admin;
        _canKick = (_canKick isNotEqualTo 0) || { isServer && hasInterface };

        if !(_canKick) then {
            LOG("Cannot kick current user, exiting.");
            throw format[LLSTRING(Launcher_InUse_Message), _inUsePlayer];
        };

        if !([format[LLSTRING(Launcher_InUseWannaKick_Message), _inUsePlayer], LLSTRING(Dialog_MainTitle), true, true] call BIS_fnc_guiMessage) then {
            LOG("User chose not to kick current user, exiting.");
            throw format[LLSTRING(Launcher_InUse_Message), _inUsePlayer];
        };

        // Broadcast terminate event. The machine with the UI open has an event
        // handler for this and will close the UI accordingly.
        [CBA_EVENT_TERMINATE_UI, [name player]] call CBA_fnc_remoteEvent;
        private _ready = waitUntil[{ isNil { missionNamespace getVariable QGVAR(agmInUse) } }, 5];

        if (isNil "_ready") then {
            ERROR("Failed to terminate UI and free up garrison manager.");
            throw LLSTRING(Launcher_FailedToKick_Message);
        };

        LOG_1("Ready status after attempting to terminate UI: %1",RETNIL(_ready));

        true;
    } catch {
        playSound "A3AP_UiFailure";
        [LLSTRING(Dialog_MainTitle), _exception] call A3A_fnc_customHint;

        false;
    };

    if !(_canOpen) exitWith {};

    missionNamespace setVariable[QGVAR(visibleMap), visibleMap];
    openMap true;

    waitUntil { !isNull findDisplay 12 };

    missionNamespace setVariable[QGVAR(preselectedLocation), if (_location == "") then { nil } else { _location }];
    LOG_1("Preselected location: %1",_location);

    [{ player selectDiarySubject "Map" }] call CBA_fnc_execNextFrame;

    private _display = findDisplay 12 createDisplay QGVAR(RscDisplayEmpty);
    if (_STK_isFob) then { _display setVariable["STK_fobGarrisonId", _location] };
    private _config = configFile >> QPREFIX >> QSUBADDON >> "Dialog";
    private _control = [_config, _display] call ESFUNC(ultimate,ui_builder,buildUI);

    _control ctrlSetFade 0;
    _control ctrlCommit 0;

    nil;
};

nil;
