if (!isServer) exitWith {};
params ["_plugins"];

private _data = _plugins getOrDefault ["STK_fobSupport", [1, [], []]];
STK_paidFobPackage = [];
STK_fobPlan = [];
STK_fobKitPlacement = [];
STK_fobGarrisons = createHashMap;
STK_fobEmplacements = createHashMap;
STK_fobSupportWritable = false;
STK_opaqueFobSupport = _data;

private _decoded = call {
    if !(_data isEqualType []) exitWith {[]};
    private _legacy = count _data == 3 && {_data isEqualTypeParams [0, [], []]} && {_data # 0 == 1};
    private _planned = count _data == 4 && {_data isEqualTypeParams [0, [], [], []]} && {_data # 0 == 2};
    private _current = count _data == 5 && {_data isEqualTypeParams [0, [], [], [], []]} && {_data # 0 == 3};
    private _withKit = count _data == 6 && {_data isEqualTypeParams [0, [], [], [], [], []]} && {_data # 0 == 4};
    private _nativeRoster = count _data == 6 && {_data isEqualTypeParams [0, [], [], [], [], []]} && {_data # 0 == 5};
    if (!_legacy && {!_planned} && {!_current} && {!_withKit} && {!_nativeRoster}) exitWith {[]};
    _data params ["", "_package", "_rows", ["_plan", []], ["_weapons", []], ["_kit", []]];
    if (_package isNotEqualTo [] && {
        count _package != 3 || {!(_package isEqualTypeParams ["", "", ""])} || {
            !((_package # 0 == "standard" && {_package # 1 == ""} && {_package # 2 == ""}) ||
            {_package # 0 == "fortified" && {_package # 1 != ""} && {_package # 2 != ""}})
        }
    }) exitWith {[]};
    if (_plan isNotEqualTo []) then {
        private _validPlan = call {
            if (_package isEqualTo [] || {count _plan != 4} || {!(_plan isEqualTypeParams [[], 0, 0, 0])}) exitWith {false};
            _plan params ["_position", "_direction", "_money", "_hr"];
            count _position == 3 && {_position isEqualTypeParams [0, 0, 0]} &&
            {(_position select [0, 2]) findIf {!finite _x || {_x < 0} || {_x >= worldSize}} == -1} && {_position # 2 == 0} &&
            {finite _direction && {_direction >= 0} && {_direction < 360}} &&
            {(_money == -1 && {_hr == -1}) || {finite _money && {finite _hr} && {_money >= 0} && {_hr >= 0} && {floor _money == _money} && {floor _hr == _hr}}}
        };
        if (!_validPlan) then {_plan = nil};
    };
    if (isNil "_plan") exitWith {[]};
    if (_kit isNotEqualTo [] && {
        _plan isEqualTo [] || {count _kit != 2} || {!(_kit isEqualTypeParams [[], 0])} || {
            _kit params ["_position", "_direction"];
            !(count _position == 3 && {_position isEqualTypeParams [0, 0, 0]} && {_position # 2 == 0} &&
                {(_position select [0, 2]) findIf {!finite _x || {_x < 0} || {_x >= worldSize}} == -1} && {finite _direction})
        }
    }) exitWith {[]};

    private _known = createHashMapFromArray ((STK_fobs select {(_x # 3) == "active"}) apply {[_x # 0, _x]});
    private _rosters = createHashMap;
    private _badRow = _rows findIf {
        if !(_x isEqualType [] && {count _x == 2} && {_x isEqualTypeParams ["", []]}) then {continueWith true};
        _x params ["_id", "_classes"];
        if (!(_id in _known) || {_id in _rosters} || {!_nativeRoster && {count _classes != 6}} || {
            _classes findIf {!(_x isEqualType "") || {_nativeRoster && {_x == ""}}} != -1
        }) then {continueWith true};
        _rosters set [_id, +_classes];
        false
    };
    if (_badRow != -1) exitWith {[]};
    private _emplacements = createHashMap;
    private _badWeapons = _weapons findIf {
        if !(_x isEqualType [] && {count _x == 2} && {_x isEqualTypeParams ["", []]}) then {continueWith true};
        _x params ["_id", "_entries"];
        if (!(_id in _rosters) || {_id in _emplacements}) then {continueWith true};
        private _roster = _rosters get _id;
        private _site = _known get _id;
        private _slots = createHashMap;
        private _badSlot = _entries findIf {
            if !(_x isEqualType [] && {count _x == 2} && {_x isEqualTypeParams [0, []]}) then {continueWith true};
            _x params ["_slot", "_state"];
            if (!(_slot in [4, 5]) || {_slot in _slots} || {count _state != 3}) then {continueWith true};
            private _entry = if (_nativeRoster) then {+_state} else {
                if (_state isEqualTypeParams [[], 0, false]) then {[_roster # _slot, _state # 0, _state # 1]} else {[]}
            };
            if !(_entry isEqualTypeParams ["", [], 0]) then {continueWith true};
            _entry params ["_class", "_pos", "_dir"];
            if !(_class != "" && {count _pos == 3} && {_pos isEqualTypeParams [0, 0, 0]} && {_pos findIf {!finite _x} == -1} &&
                {finite _dir && {_dir >= 0 && {_dir < 360}}} && {_pos distance2D (_site # 1) <= (_site # 4)}) then {continueWith true};
            _slots set [_slot, _entry];
            false
        };
        if (_badSlot != -1) then {continueWith true};
        _emplacements set [_id, _slots];
        false
    };
    if (_badWeapons != -1) exitWith {[]};
    if (!_nativeRoster) then {
        private _rifle = A3A_faction_reb getOrDefault ["unitRifle", ""];
        {
            private _id = _x;
            private _legacySlots = _rosters get _id;
            private _units = (_legacySlots select [0, 4]) - [""];
            private _weapons = _emplacements getOrDefault [_id, createHashMap];
            private _site = _known get _id;
            {
                private _class = _legacySlots # _x;
                if (_class == "") then {continue};
                if (_rifle != "") then {_units pushBack _rifle};
                if !(_x in _weapons) then {
                    private _pos = [_site, _x] call STK_fnc_fobDefensePosition;
                    _weapons set [_x, [_class, _pos, (_site # 1) getDir _pos]];
                };
            } forEach [4, 5];
            _rosters set [_id, _units];
            _emplacements set [_id, _weapons];
        } forEach (keys _rosters);
    };
    [+_package, _rosters, +_plan, _emplacements, +_kit]
};

if (_decoded isEqualTo []) exitWith {["Invalid FOB support data: establishment and garrison are read-only; original data will be retained.", true] call STK_fnc_log};
_decoded params ["_package", "_rosters", "_plan", "_emplacements", "_kit"];
STK_paidFobPackage = _package;
STK_fobGarrisons = _rosters;
STK_fobPlan = _plan;
STK_fobKitPlacement = _kit;
STK_fobEmplacements = _emplacements;
STK_fobSupportWritable = true;
