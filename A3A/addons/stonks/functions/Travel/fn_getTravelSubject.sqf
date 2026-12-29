// Returns [object to move, denial message]. Never selects another squad member.
params ["_traveller"];

if (!alive _traveller || {_traveller getVariable ["incapacitated", false]}) exitWith {
    [objNull, localize "STR_A3AP_rally_unconscious"]
};
if (_traveller != (_traveller getVariable ["owner", _traveller])) exitWith {
    [objNull, localize "STR_A3A_Dialogs_fast_travel_no_controlai"]
};
if ((getPlayerUID _traveller) in (missionNamespace getVariable ["A3A_FFPun_Jailed", []])) exitWith {
    [objNull, localize "STR_A3A_Dialogs_fast_travel_no_ff"]
};

private _vehicle = objectParent _traveller;
if (!isNull _vehicle && {driver _vehicle != _traveller}) exitWith {
    [objNull, localize "STR_A3A_Dialogs_fast_travel_only_drivers"]
};

private _subject = vehicle _traveller;
if (!isNil {_subject getVariable "SA_Tow_Ropes"} || {!isNull (ropeAttachedTo _subject)}) exitWith {
    [objNull, localize "STR_A3A_Dialogs_fast_travel_no_towing"]
};
if (!local _subject || {!isNull (attachedTo _subject)} || {
    !isNull _vehicle && {!canMove _vehicle || {_vehicle isKindOf "Ship"} ||
        {_vehicle isKindOf "StaticWeapon"} || {_vehicle isKindOf "Air" && {!isTouchingGround _vehicle}}}
}) exitWith {
    [objNull, "You cannot fast travel in this vehicle or while attached to another object."]
};

[_subject, ""]
