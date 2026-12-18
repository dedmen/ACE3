#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Player EntityRespawned mission handler: ends any active transmission and
 * pushes the new state. It does NOT re-arm the vehicle-change handlers: the
 * engine transfers GetInMan/GetOutMan to the respawned unit when they were
 * assigned where the unit was local, so a second install would fire every
 * vehicle change twice.
 *
 * Arguments:
 * 0: Unit <OBJECT> (the respawned unit; only `player` is handled)
 *
 * Return Value:
 * None
 *
 * Example:
 * addMissionEventHandler ["EntityRespawned", ace_tacphone_radio_fnc_onPlayerRespawned]
 *
 * Public: No
 */

params ["_unit"];

if (_unit != player) exitWith {};

["respawn"] call FUNC(stopTransmit);
call FUNC(commitRevision);
call FUNC(pushRadioState);
