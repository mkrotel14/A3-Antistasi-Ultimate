// Split the listen-server player from remote clients; client-only RPCs need not target server ID 2.
if (!isServer || {isRemoteExecuted}) exitWith {};
params ["_args", "_functionName", "_targets"];
private _clients = _targets select {isPlayer _x && {owner _x > 2}};
if (_clients isNotEqualTo []) then {_args remoteExecCall [_functionName, _clients]};
if (hasInterface && {player in _targets}) then {_args call (missionNamespace getVariable _functionName)};
