private _settings = configFile >> "STK_Settings" >> "Orbital";
["supportCost", "airstrikeCost", "hrCost", "resourceCost"] apply {getNumber (_settings >> _x)}
