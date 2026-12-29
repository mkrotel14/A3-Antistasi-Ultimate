params ["_position", "_direction"];
private _settings = configFile >> "STK_Settings" >> "FOB";
private _objects = _settings >> "Objects";
private _classes = (["core", "flag", "arsenal"] apply {getText (_objects >> _x)}) + ["", "", getText (_objects >> "laptop")];
private _serial = count STK_fobs + 1;
private _id = format ["STK_fob_%1", _serial];
while {markerShape _id != "" || {STK_fobs findIf {toLower (_x # 0) == toLower _id} != -1}} do {
    _serial = _serial + 1;
    _id = format ["STK_fob_%1", _serial];
};
[_id, _position, _direction, "active", getNumber (_settings >> "serviceRadius"), getNumber (_settings >> "minimumSeparation"), _classes]
