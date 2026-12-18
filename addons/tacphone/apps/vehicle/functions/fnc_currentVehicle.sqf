#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * The local player's current vehicle and driver state in one call, so the
 * push paths do not each repeat the isNull player -> vehicle -> on-foot ->
 * driver guard stack.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * ARRAY [Vehicle <OBJECT>, IsDriver <BOOL>]: the vehicle the player is in,
 * or objNull when on foot (a dead player reads on foot too); IsDriver is
 * true only when the player is that vehicle's driver.
 *
 * Example:
 * [] call ace_tacphone_vehicle_fnc_currentVehicle
 *
 * Public: No
 */

private _vehicle = if (isNull player) then { objNull } else { vehicle player };
if (_vehicle isEqualTo objNull || _vehicle isEqualTo player) exitWith { [objNull, false] };
[_vehicle, driver _vehicle isEqualTo player]
