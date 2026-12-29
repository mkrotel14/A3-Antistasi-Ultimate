// Optional ID narrows the check to the FOB supplying an interaction.
params [["_position", objNull, [objNull, []]], ["_id", "", [""]]];
if (_position isEqualType objNull && {isNull _position}) exitWith {false};

if (isServer) exitWith {
    STK_fobs findIf {
        _x params ["_siteId", "_centre", "", "_state", "_radius"];
        _state == "active" && {(_id == "" || {_siteId == _id})} && {_position distance2D _centre <= _radius} && {
            private _objects = STK_fobObjects getOrDefault [_siteId, []];
            _objects isNotEqualTo [] && {alive (_objects # 0)}
        }
    } != -1
};

private _sites = (missionNamespace getVariable ["STK_fobClientState", [[], []]]) # 0;
_sites findIf {
    _x params ["_siteId", "_centre", "_radius"];
    (_id == "" || {_siteId == _id}) && {_position distance2D _centre <= _radius}
} != -1
