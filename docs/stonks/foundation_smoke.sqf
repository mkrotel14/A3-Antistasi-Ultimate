// Run on the server of a disposable mission with the Stonks addon loaded.
if (!isServer) exitWith {[["Must run on server", false]]};
if (STK_fobKitIssued || {(missionNamespace getVariable ["A3A_externalGarrisonLocations", []]) isNotEqualTo []}) exitWith {
    [["Use a disposable campaign with no active FOB or issued deployment kit", false]]
};

private _restore = [STK_fobs, STK_fobSaveWritable, STK_lastFobSave];
private _supportRestore = [STK_paidFobPackage, STK_fobPlan, STK_fobGarrisons, STK_fobSupportWritable, STK_opaqueFobSupport, STK_fobEmplacements, STK_fobKitPlacement];
private _results = [];
private _restoreTier = tierWar;
private _key = "STK_fobSaveData";
private _classes = ["Land_Cargo_HQ_V1_F", "Flag_FIA_F", "Box_NATO_Equip_F", "", "Land_MapBoard_F", "Land_Laptop_unfolded_F"];
private _records = [
    ["STK_fob_1", [500, 1000, 0], 90, "active", 75, 500, _classes],
    ["STK_fob_2", [1500, 2000, 0], 0, "destroyed", 75, 500, _classes]
];

isNil {
    [createHashMap] call STK_fnc_loadFobs;
    _results pushBack ["Old save starts empty and writable", STK_fobs isEqualTo [] && {STK_fobSaveWritable}];

    STK_fobs = +_records;
    private _plugins = createHashMapFromArray [["SmokeOtherPlugin", true]];
    [_plugins] call STK_fnc_saveFobs;
    STK_fobs = [];
    [_plugins] call STK_fnc_loadFobs;
    _results pushBack ["Active and destroyed records round-trip", STK_fobs isEqualTo _records];
    _results pushBack ["Other plugin data survives", _plugins get "SmokeOtherPlugin"];

    private _fromTest02 = +(_records # 0);
    (_fromTest02 # 6) set [3, "Box_CSAT_Equip_F"];
    _results pushBack ["Test 02's retired slot is ignored", ([1, [_fromTest02]] call STK_fnc_isValidFobSave) && {
        ([_fromTest02] call STK_fnc_fobLayout) isEqualTo ([_records # 0] call STK_fnc_fobLayout)
    }];

    (STK_fobs # 0) set [0, "STK_FOB_2"];
    private _fallback = createHashMap;
    [_fallback] call STK_fnc_saveFobs;
    _results pushBack ["Duplicate ID uses last valid snapshot", (_fallback get _key) isEqualTo [1, _records]];

    private _future = [999, ["future format"]];
    [createHashMapFromArray [[_key, _future]]] call STK_fnc_loadFobs;
    _results pushBack ["Unknown version leaves registry empty and read-only", STK_fobs isEqualTo [] && {!STK_fobSaveWritable}];
    [_fallback] call STK_fnc_saveFobs;
    _results pushBack ["Unknown version survives subsequent save", (_fallback get _key) isEqualTo _future];

    private _malformed = [1, [["STK_fob_3", objNull, 0, "active", 75, 500, _classes]]];
    [createHashMapFromArray [[_key, _malformed]]] call STK_fnc_loadFobs;
    [_fallback] call STK_fnc_saveFobs;
    _results pushBack ["Malformed record remains opaque and read-only", (_fallback get _key) isEqualTo _malformed && {!STK_fobSaveWritable}];

    STK_fobs = +_records;
    private _legacyCredit = ["standard", "", ""];
    [createHashMapFromArray [["STK_fobSupport", [1, _legacyCredit, []]]]] call STK_fnc_loadFobSupport;
    _results pushBack ["Test 04 purchase becomes credit without a planned site", STK_paidFobPackage isEqualTo _legacyCredit && {STK_fobPlan isEqualTo []} && {STK_fobSupportWritable}];

    private _centre = worldSize / 2;
    private _plan = [[_centre, _centre, 0], 90, 2500, 10];
    STK_fobPlan = +_plan;
    private _support = createHashMap;
    [_support] call STK_fnc_saveFobSupport;
    STK_fobPlan = [];
    [_support] call STK_fnc_loadFobSupport;
    _results pushBack ["Pending site and charge round-trip", STK_fobPlan isEqualTo _plan && {STK_paidFobPackage isEqualTo _legacyCredit} && {STK_fobSupportWritable} && {STK_fobKitPlacement isEqualTo []}];

    private _checkpoint = [[_centre - 100, _centre, 0], 180];
    STK_fobKitPlacement = _checkpoint;
    [_support] call STK_fnc_saveFobSupport;
    STK_fobKitPlacement = [];
    [_support] call STK_fnc_loadFobSupport;
    _results pushBack ["Deployment crate checkpoint and plan round-trip", STK_fobKitPlacement isEqualTo _checkpoint && {STK_fobPlan isEqualTo _plan} && {!STK_fobKitIssued}];
    private _badKit = [4, _legacyCredit, [], [], [], _checkpoint];
    [createHashMapFromArray [["STK_fobSupport", _badKit]]] call STK_fnc_loadFobSupport;
    [_support] call STK_fnc_saveFobSupport;
    _results pushBack ["Checkpoint without a pending plan is rejected and preserved", !STK_fobSupportWritable && {(_support get "STK_fobSupport") isEqualTo _badKit}];

    private _active = ["STK_fob_migration", [_centre, _centre, 0], 90, "active", 75, 500, _classes];
    STK_fobs = [_active];
    private _rifle = A3A_faction_reb getOrDefault ["unitRifle", "B_Soldier_F"];
    private _weaponClass = "B_static_AA_F";
    private _placed = [[_centre + 25, _centre, 0], 90, false];
    private _legacyRoster = [_rifle, _rifle, "", "", _weaponClass, ""];
    private _migration = createHashMapFromArray [["STK_fobSupport", [3, [], [[_active # 0, _legacyRoster]], [], [[_active # 0, [[4, _placed]]]]]]];
    [_migration] call STK_fnc_loadFobSupport;
    private _check = {
        (STK_fobGarrisons get (_active # 0)) isEqualTo [_rifle, _rifle, _rifle] && {
            ((STK_fobEmplacements get (_active # 0)) get 4) isEqualTo [_weaponClass, _placed # 0, _placed # 1]
        }
    };
    _results pushBack ["Old infantry and paid crew become a stock roster, moved weapon stays separate", call _check];
    [_migration] call STK_fnc_saveFobSupport;
    [_migration] call STK_fnc_loadFobSupport;
    _results pushBack ["Native roster and emplacement round-trip", call _check && {((_migration get "STK_fobSupport") # 0) == 5}];

    tierWar = 1;
    private _atOne = call STK_fnc_fobLimit;
    tierWar = 2;
    private _atTwo = call STK_fnc_fobLimit;
    tierWar = 11;
    private _atEleven = call STK_fnc_fobLimit;
    tierWar = _restoreTier;
    private _cap = getNumber (configFile >> "STK_Settings" >> "FOB" >> "maxCount");
    _results pushBack ["FOB capacity follows War Level up to the cap", [_atOne, _atTwo, _atEleven] isEqualTo ([1, 2, 10] apply {_x min _cap})];

    STK_paidFobPackage = _supportRestore # 0;
    STK_fobPlan = _supportRestore # 1;
    STK_fobGarrisons = _supportRestore # 2;
    STK_fobSupportWritable = _supportRestore # 3;
    STK_opaqueFobSupport = _supportRestore # 4;
    STK_fobEmplacements = _supportRestore # 5;
    STK_fobKitPlacement = _supportRestore # 6;
    STK_fobs = _restore # 0;
    STK_fobSaveWritable = _restore # 1;
    STK_lastFobSave = _restore # 2;
};
_results
