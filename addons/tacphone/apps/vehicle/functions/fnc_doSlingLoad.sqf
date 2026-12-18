#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Attaches or releases the sling-load hook. Attach picks the first
 * (nearest) candidate the shared scan (fnc_scanSlingTargets) marks as
 * slingloadable, so the scope and the Hook agree on the pick; release
 * detaches any cargo. The attach record is per helicopter (keyed by the
 * heli's netId), so two cargo helis keep independent loads and restores.
 *
 * Arguments:
 * 0: Vehicle <OBJECT> (the helicopter)
 * 1: State <BOOL> (true = attach, false = release)
 *
 * Return Value:
 * ARRAY [true, cargoNetId] on success ("" when releasing), [false, "error"] on failure
 *
 * Example:
 * [vehicle player, true] call ace_tacphone_vehicle_fnc_doSlingLoad
 *
 * Public: No
 */

params ["_vehicle", "_state"];

if (_state) then {
    // The shared scan (scope payload and Hook pick agree on the pick) is
    // nearest first and carries the hook's real verdict per pair: the game's
    // canSlingLoad AND the native attach reach (SLING_ATTACH_2D /
    // SLING_ATTACH_HEIGHT), so an out-of-range cargo is never picked. The
    // first pair with a true verdict is the nearest slingloadable cargo. The
    // radius is SLING_SCAN_RADIUS by design: the scope shows what the hook
    // will pick.
    private _candidates = [_vehicle, SLING_SCAN_RADIUS] call FUNC(scanSlingTargets);
    private _cargo = objNull;

    {
        if (_x select 1) then {
            _cargo = _x select 0;
            breakOut "";
        };
    } forEach _candidates;

    if (isNull _cargo) exitWith { [false, "no cargo in range"] };

    // The rope attach flag must be up on both ends for setSlingLoad; remember
    // both old states so a failed attach changes nothing and a release can
    // restore them.
    private _wasRopeAttach = ropeAttachEnabled _cargo;
    private _wasHeliRopeAttach = ropeAttachEnabled _vehicle;
    _vehicle enableRopeAttach true;
    _cargo enableRopeAttach true;

    // Keyed by heli netId: a second heli attaching its own load must not
    // overwrite the first heli's release state.
    if (isNil QGVAR(slingCargo)) then {
        GVAR(slingCargo) = createHashMap;
    };
    GVAR(slingCargo) set [netId _vehicle, [_cargo, _wasRopeAttach, _wasHeliRopeAttach]];

    if (_vehicle setSlingLoad _cargo) exitWith {
        [true, netId _cargo]
    };

    GVAR(slingCargo) deleteAt netId _vehicle;
    _cargo enableRopeAttach _wasRopeAttach;
    _vehicle enableRopeAttach _wasHeliRopeAttach;
    [false, "sling load failed"]
} else {
    _vehicle setSlingLoad objNull;

    // A heli without an attach record (never attached here, or already
    // released) has nothing to restore; getOrDefault's default doubles as
    // the presence test and deleteAt only ever runs on a present key.
    if (isNil QGVAR(slingCargo)) exitWith {
        [true, ""]
    };
    private _key = netId _vehicle;
    private _last = GVAR(slingCargo) getOrDefault [_key, []];
    if (count _last > 0) then {
        GVAR(slingCargo) deleteAt _key;
        _last params ["_lastCargo", "_lastWasRopeAttach", "_lastHeliRopeAttach"];
        if (!isNull _lastCargo) then {
            _lastCargo enableRopeAttach _lastWasRopeAttach;
        };
        _vehicle enableRopeAttach _lastHeliRopeAttach;
    };

    [true, ""];
};
