private _cap = getNumber (configFile >> "STK_Settings" >> "FOB" >> "maxCount");
((floor (missionNamespace getVariable ["tierWar", 1])) max 1) min (floor _cap max 0) min 10
