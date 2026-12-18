#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Shows the non-interactive TacPhone HUD (RscTitles element positioned by CfgUIGrids).
 *
 * Arguments:
 * None
 *
 * Return Value:
 * None
 *
 * Example:
 * [] call ace_tacphone_fnc_loadPhoneHud
 *
 * Public: No
 */
// Keep the stored layout height in sync with the height we are about to draw
[] call FUNC(syncGridHeight);

private _layer = QGVAR(HUDDisplay) call BIS_fnc_rscLayer;
_layer cutRsc [QGVAR(HUDDisplay), "PLAIN", 0, true];

//The display may not exist until the next frame; link the browser reference then, retrying for a bounded number of frames.
GVAR(hudLinkTries) = 0;
GVAR(hudLinkCode) = {
    if (GVAR(currentShowMode) != DISPLAY_MODE_HUD) exitWith {};
    private _display = uiNamespace getVariable [QGVAR(HUDDisplay), displayNull];
    if (isNull _display) exitWith {
        if (GVAR(hudLinkTries) < 10) then {
            GVAR(hudLinkTries) = GVAR(hudLinkTries) + 1;
            [GVAR(hudLinkCode), []] call CBA_fnc_execNextFrame;
        };
    };
    [_display displayCtrl IDC_TACPHONE_APP] call FUNC(linkPhoneControl);
};
[GVAR(hudLinkCode), []] call CBA_fnc_execNextFrame;
