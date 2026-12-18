#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Player EntityRespawned mission handler. Cancels a drop in flight (the new
 * unit cannot confirm it), resets the wheel-brake flag and the crew handler
 * map so the next anim interest activation re-registers it. The
 * vehicle-change handlers installed in XEH_postInit are persistent on
 * respawn and must not be re-installed here (audit F72, same finding as the
 * radio app's respawn handler).
 *
 * Arguments:
 * 0: Unit <OBJECT> (the respawned unit)
 *
 * Return Value:
 * None
 *
 * Example:
 * addMissionEventHandler ["EntityRespawned", ace_tacphone_vehicle_fnc_onPlayerRespawned]
 *
 * Public: No
 */

params ["_unit"];

if (_unit != player) exitWith {};

// A drop in flight can no longer be confirmed by the new unit
"respawned" call FUNC(cancelAirdrop);

// The brake toggle was the old unit's; the new unit starts unbraked (the
// vehicle-change handler resets it again on the next GetIn/GetOut).
GVAR(wheelsBrake) = false;

// The GetInMan/GetOutMan/SeatSwitchedMan handlers installed in XEH_postInit
// are persistent on respawn (assigned where the unit was local), so they
// must not be re-added here: a re-install would fire every vehicle change
// twice.

// The crew handlers persist on the unit across respawn; remove the stored
// ids first so the next anim activation re-registers cleanly.
if (!isNil QGVAR(crewEventHandlers)) then {
    if (!isNull player) then {
        private _handlers = GVAR(crewEventHandlers);

        {
            private _id = _handlers get _x;

            if (!isNil "_id") then {
                player removeEventHandler [_x, _id];
            };
        } forEach keys _handlers;
    };

    GVAR(crewEventHandlers) = nil;
};
