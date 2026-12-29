class CfgRemoteExec {
    // List of Functions allowed to be sent from client via remoteExec
    class Functions {
        mode = 2;           // 0: Completely blocked,   1: Blocked by default,      2: Allow All
        jip = 1;            // 0: No JIP,               1: JIP Allowed
        allowedTargets = 0; // 0: All machines,         1: Only to other clients,      2: Only to server

        class STK_fnc_fobRequestServer { allowedTargets = 2; jip = 0; };
        class STK_fnc_fobGarrisonRequest { allowedTargets = 2; jip = 0; };

        class STK_fnc_requestFobMission { allowedTargets = 2; jip = 0; };
        class STK_fnc_buyFobStatic { allowedTargets = 2; jip = 0; };
        class STK_fnc_requestOrbitalSupport { allowedTargets = 2; jip = 0; };
        class STK_fnc_answerOrbitalInvite { allowedTargets = 2; jip = 0; };
        class STK_fnc_orbitalInvite { allowedTargets = 1; jip = 0; };
        class STK_fnc_orbitalClientTransit { allowedTargets = 1; jip = 0; };
        class STK_fnc_orbitalClientEffects { allowedTargets = 1; jip = 0; };

    };

    // List of Commands allowed to be sent from client via remoteExec
    class Commands {
        mode = 2;           // 0: Completely blocked,   1: Blocked by default,      2: Allow All
        jip = 1;            // 0: No JIP,               1: JIP Allowed
        allowedTargets = 0; // 0: All machines,         1: Only to other clients,   2: Only to server

    };
};
