params ["_message", ["_isError", false]];

if (_isError || {getNumber (configFile >> "STK_Settings" >> "diagnostics") > 0}) then {
    diag_log format ["[STK] %1: %2", ["INFO", "ERROR"] select _isError, _message];
};
