class Extended_PreInit_EventHandlers
{
    class STK_main
    {
        init = QUOTE(call COMPILE_SCRIPT(XEH_preInit));
    };
};

class Extended_PostInit_EventHandlers
{
    class STK_main
    {
        serverInit = QUOTE(call COMPILE_SCRIPT(XEH_postInitServer));
        clientInit = QUOTE(call COMPILE_SCRIPT(XEH_postInitClient));
    };
};
