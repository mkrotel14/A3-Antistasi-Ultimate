#include "script_component.hpp"

if (!isServer) exitWith {};

STK_fobs = [];
STK_fobObjects = createHashMap;
STK_fobPlan = [];
STK_fobBuildRetryAt = 0;
STK_fobKit = objNull;
STK_fobKitIssued = false;
STK_fobKitPlacement = [];
STK_fobKitThreatAt = -1;
STK_paidFobPackage = [];
STK_fobGarrisons = createHashMap;
STK_fobWeapons = createHashMap;
STK_fobGarrisonScripts = createHashMap;
STK_fobGarrisonRefresh = [];
STK_fobEmplacements = createHashMap;
STK_fobArsenalPositions = createHashMap;
STK_fobDefenseActive = "";
STK_fobDefenseNextAt = 0;
STK_fobDefenseSerial = 0;
STK_fobSupportWritable = true;
STK_opaqueFobSupport = [];
STK_orbitalOperation = createHashMap;
STK_orbitalNextId = 0;
STK_fobReady = false;
STK_fobSaveWritable = true;
STK_lastFobSave = [STK_FOB_SAVE_VERSION, []];
