class STK_Settings
{
    diagnostics = 0;

    class FOB
    {
        maxCount = 10; // Campaign cap; current War Level can impose a lower limit.
        arrivalRadius = 35;
        fortifiedMinWarLevel = 5;
        resourceCost = 2500;
        hrCost = 10;
        serviceRadius = 75;
        minimumSeparation = 500;
        hostileSiteBuffer = 100;
        reserveDestroyedSites = 1;

        class Defenses
        {
            aaCost = 900;
            atCost = 750;

        };

        class DeploymentKit
        {
            crate = "Land_FoodSacks_01_cargo_brown_F";
            hqRadius = 65;
            seizureRadius = 25;
            contestRadius = 30;
            seizureSeconds = 60;
        };

        class Raids
        {
            enabled = 1;
            minWarLevel = 3;
            groundSupportWarLevel = 4;
            armorSupportWarLevel = 6;
            helicopterSupportWarLevel = 7;
            planeSupportWarLevel = 9;
            initialGrace = 900;
            cooldown = 1800;
            playerRadius = 350;
            enemySiteRange = 4000;
            warningSeconds = 120;
            holdSeconds = 600;
            captureRadius = 60;
            captureInfantry = 2;
            captureSeconds = 60;
        };

        class Objects
        {

            core = "Land_Cargo_HQ_V1_F";
            flag = "Flag_FIA_F";
            arsenal = "Box_NATO_Equip_F";


            laptop = "Land_Laptop_unfolded_F";
        };
    };

    class Orbital
    {
        supportCost = 1;
        airstrikeCost = 1;
        hrCost = 10;
        resourceCost = 10000;
        stagingRadius = 50;
        inviteSeconds = 5;
        descentSeconds = 12;
        fallbackPod = "SpaceshipCapsule_01_F";
    };

    class Disguise
    {
        cooldown = 60;
        rebelProximityRadius = 25;
    };
};
