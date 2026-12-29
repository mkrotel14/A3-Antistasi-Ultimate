class CfgFunctions
{
    class STK
    {
        class Foundation
        {
            file = QPATHTOFOLDER(functions\Foundation);
            class log {};
        };
        class Travel
        {
            file = QPATHTOFOLDER(functions\Travel);
            class getTravelSubject {};
            class travelPersonal {};
        };
        class Orbital
        {
            file = QPATHTOFOLDER(functions\Orbital);
            class requestOrbitalSupport {};
            class answerOrbitalInvite {};
            class orbitalEligible {};
            class orbitalCost {};
            class orbitalCostDenial {};
            class finishOrbitalSupport {};
            class orbitalLandingPlan {};
            class sendOrbitalClient {};
            class runOrbitalSupport {};
            class orbitalInvite {};
            class orbitalClientTransit {};
            class orbitalClientEffects {};
        };
        class FOB
        {
            file = QPATHTOFOLDER(functions\FOB);
            class isValidFobSave {};
            class loadFobs {};
            class saveFobs {};
            class getFobTravelMarkers {};
            class publishFobTravelMarkers {};
            class fobEstablishCost {};
            class fobLimit {};
            class fobPlannedRecord {};
            class publishFobPlan {};
            class tryBuildFobPlan {};
            class spawnFobKit {};
            class checkFobKit {};
            class removeFobKit {};
            class fobRequestServer {};
            class fobLayout {};
            class validateFobPlacement {};
            class spawnFob {};
            class destroyFob {};
            class removeFob {};


            class publishFobs {};
            class isAtFob {};
            class initFobActions {};
            class openFobGarrison {};
            class fobGarrisonRequest {};
            class spawnFobEmplacement {};
            class registerFobGarrison {};
            class updateFobGarrisons {};
            class fobDefensePosition {};
            class clearFobDefenders {};
            class loadFobSupport {};
            class saveFobSupport {};
            class isValidFobArsenalPlacement {};
            class loadFobArsenals {};
            class saveFobArsenals {};
            class openFobMissionMenu {};
            class requestFobMission {};
            class validateFobMissionOrigin {};
            class fobMissionOriginHook {};
            class findFobMissionCratePosition {};
            class startFobDefense {};
            class runFobDefense {};
            class spawnFobRaidSupport {};
            class fobStaticCatalog {};
            class openFobStaticShop {};
            class buyFobStatic {};
        };
    };
};
