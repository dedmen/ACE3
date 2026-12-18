#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Per-frame sling scope update, running at SLING_UPDATE_INTERVAL while a
 * client holds INTEREST_SLING. Pushes the 5 Hz Vehicle.Sling payload to the
 * phones.
 *
 * Arguments:
 * 0: PFH arguments <ARRAY> (unused)
 * 1: PFH handle <NUMBER> (unused)
 *
 * Return Value:
 * None
 *
 * Example:
 * [] call ace_tacphone_vehicle_fnc_pushSling
 *
 * Public: No
 */

params ["_args", "_handle"];

ACE_TACPHONE_REQUIRE_INTEREST(INTEREST_SLING);
private _current = [] call FUNC(currentVehicle);
if (isNull (_current param [0])) exitWith {};
if !(_current param [1]) exitWith {};
private _vehicle = _current param [0];

private _update = [_vehicle] call FUNC(buildSlingPayload);
_update set ["a", "ACE_TacPhone_Vehicle"];
_update set ["c", "Vehicle.Sling"];

[_update] call EFUNC(tacphone,sendCommandToPhone);
