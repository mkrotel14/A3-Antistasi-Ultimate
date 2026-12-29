// Network ingress: authenticate here, while the engine's sender ID is available.
if (!isServer || {!isRemoteExecuted}) exitWith {};
private _sender = remoteExecutedOwner;
params [["_type", "", [""]], ["_caller", objNull, [objNull]], ["_laptop", objNull, [objNull]]];
private _reject = {
    diag_log format ["[STK] FOB mission ingress rejected (owner %1): %2", _sender, _this];
    if (_sender >= 2) then {["FOB Missions", _this] remoteExecCall ["A3A_fnc_customHint", _sender]};
};
if (isRemoteExecutedJIP || {canSuspend}) exitWith {"Invalid mission request transport." call _reject};
if (_sender < 2 || {!isPlayer _caller} || {owner _caller != _sender}) exitWith {"The mission request could not be matched to your player." call _reject};
if !(_type in ["AS", "CON", "DES", "LOG", "SUPP", "RES", "CONVOY", "RAN"]) exitWith {"Unknown FOB mission type." call _reject};

diag_log format ["[STK] FOB mission ingress: %1 from owner %2", _type, _sender];
// Enter through the server's next-frame handler, outside the remote execution context.
[{_this spawn A3A_fnc_missionRequest}, [_type, _sender, false, [_caller, _laptop, _sender]]] call CBA_fnc_execNextFrame;
