#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Points a CT_CONTROL_REF control at the invisible background TacPhone browser and matches the browser resolution to the control size.
 *
 * Arguments:
 * 0: Reference control <CONTROL>
 *
 * Return Value:
 * None
 *
 * Example:
 * [ctrl] call ace_tacphone_fnc_linkPhoneControl
 *
 * Public: No
 */

params ["_control"];

private _source = uiNamespace getVariable [QGVAR(appSection), controlNull];
if (isNull _source) exitWith { ERROR("TacPhone background browser is not available"); };

// Keep the `==` form: HEMTT compares the undefined __GAME_VER_MIN__ as a
// string at build time (any other operator is a PE error); the game
// preprocessor re-evaluates the directive per running version at load.
// The pragma makes HEMTT skip the unsupported builtin (PE26) and leave the
// directive for the game preprocessor, as intended above.
#pragma hemtt flag pe26_ignore_unsupported_builtin
#if __GAME_VER_MIN__ == 22
_control ctrlWebBrowserAction ["SetControlReference", _source];
#else
// SetControlReference is gone on v23+: needs ctrlSetProperty (audit F4).
#endif

private _ctrlPos = ctrlPosition _control;
_source ctrlWebBrowserAction ["SetBrowserInternalSize", (round ((_ctrlPos select 2) / pixelW)) max 1, (round ((_ctrlPos select 3) / pixelH)) max 1];
