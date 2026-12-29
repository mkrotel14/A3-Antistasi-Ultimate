// Call after creating, restoring, destroying or removing a FOB marker. The marker name is the FOB record ID.
if (!isServer) exitWith {};

private _activeMarkers = (STK_fobs select {
    (_x # 3) == "active" && {private _objects = STK_fobObjects getOrDefault [_x # 0, []]; alive (_objects param [0, objNull])}
}) apply {_x # 0};
missionNamespace setVariable ["STK_fobTravelMarkers", _activeMarkers select {markerShape _x != ""}, true];
