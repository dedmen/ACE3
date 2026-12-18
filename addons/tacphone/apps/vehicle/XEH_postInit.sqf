#include "script_component.hpp"

// Anim and state streams are demand driven: they only run while a client holds the matching interest.
// See FUNC(onInterestChanged).
// Re-init guard: if postInit runs again while the previous registration still
// lives, remove the stored ids first so the handlers never double up.
if (!isNil QGVAR(interestEhIds)) then {
    {
        _x call CBA_fnc_removeEventHandler;
    } forEach GVAR(interestEhIds);
};

// The last entry: a client joining the cargo interest while another client
// already holds it gets no transition event; hand it the current inventory
// snapshot (the transition path pushes one for the first holder).
GVAR(interestEhIds) = [
    ["ace_tacphone_interestActivated", ["ace_tacphone_interestActivated", {
        [_this select 0, true] call FUNC(onInterestChanged);
    }] call CBA_fnc_addEventHandler],
    ["ace_tacphone_interestDeactivated", ["ace_tacphone_interestDeactivated", {
        [_this select 0, false] call FUNC(onInterestChanged);
    }] call CBA_fnc_addEventHandler],
    ["ace_tacphone_interestClientActivated", ["ace_tacphone_interestClientActivated", {
        if ((_this select 0) isEqualTo INTEREST_CARGO) then {
            [] call FUNC(pushCargo);
        };
    }] call CBA_fnc_addEventHandler]
];

// Crew and vehicle changes are one-off pushes, they do not depend on an interest.
// Raw GetInMan/GetOutMan unit handlers on the player: the engine fires them
// with [unit, role, vehicle, turret(, isEject)] for moveIn/moveOut, the
// GetInXXXX/GetOut actions and key presses. CBA_fnc_addPlayerEventHandler
// does not know these events (it returns -1). These handlers persist across
// respawn, so FUNC(onPlayerRespawned) must not reinstall them: a re-install
// would fire every vehicle change twice.
// Client-only: on a dedicated server / headless client `player` is objNull
// (and unguarded, addEventHandler would error), so both predicates guard the
// install; hasInterface covers the headless-with-interface edge.
// Same re-init hazard as above: the unit handlers persist, so a re-run would
// stack a second set on top of the first.
if (!isNil QGVAR(unitEventHandlers)) then {
    if (!isNull player) then {
        private _handlers = GVAR(unitEventHandlers);

        {
            private _id = _handlers get _x;

            if (!isNil "_id") then {
                player removeEventHandler [_x, _id];
            };
        } forEach keys _handlers;
    };

    GVAR(unitEventHandlers) = nil;
};

if (!isNull player && {hasInterface}) then {
    private _handlers = createHashMap;

    _handlers set ["GetInMan", player addEventHandler ["GetInMan", FUNC(onVehicleChanged)]];
    _handlers set ["GetOutMan", player addEventHandler ["GetOutMan", FUNC(onVehicleChanged)]];
    _handlers set ["SeatSwitchedMan", player addEventHandler ["SeatSwitchedMan", FUNC(onSeatSwitched)]];

    GVAR(unitEventHandlers) = _handlers;
};

addMissionEventHandler ["EntityRespawned", FUNC(onPlayerRespawned)];
