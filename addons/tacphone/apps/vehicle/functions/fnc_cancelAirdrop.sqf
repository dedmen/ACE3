#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Cancels an in-flight airdrop: pushes the one-off Vehicle.Airdrop
 * cancelled update and clears the active drop. Called by the paths that
 * leave the dropping aircraft behind (vehicle change, seat switch, respawn). The in-game
 * progress bar needs no teardown here: its condition block fails on the next
 * frame once GVAR(airdropActive) no longer matches the drop's id, and the bar
 * stops and cuts its own display (errorCode 3).
 *
 * Arguments:
 * 0: Reason <STRING> (machine-readable cancel reason for the push)
 *
 * Return Value:
 * None
 *
 * Example:
 * ["vehicle changed"] call ace_tacphone_vehicle_fnc_cancelAirdrop
 *
 * Public: No
 */

params ["_reason"];

if (isNil QGVAR(airdropActive)) exitWith {};
["cancelled", GVAR(airdropActive), 0, _reason] call FUNC(pushAirdrop);
GVAR(airdropActive) = nil;
