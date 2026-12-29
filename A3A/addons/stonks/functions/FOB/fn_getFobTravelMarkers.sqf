// The server publishes only active FOBs with real markers. Also handle marker deletion or JIP ordering.
(missionNamespace getVariable ["STK_fobTravelMarkers", []]) select {markerShape _x != ""}
