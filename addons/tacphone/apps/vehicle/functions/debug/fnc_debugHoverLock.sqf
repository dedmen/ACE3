#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Debug-only hover lock for the live test suite: pins the player's vehicle
 * at a fixed ATL position with zero velocity and level attitude, so the
 * airdrop and sling legs do not race the free fall of an engine-off
 * teleport. One lock at a time; locking again replaces it. The per-frame
 * handler removes itself when the vehicle is gone (deleted or destroyed) or
 * when the player left it (dismount, respawn), an explicit unlock stops it,
 * and CBA drops any leftover handle with the mission - no handler outlives
 * its scene.
 *
 * Arguments:
 * 0: Request <HASHMAP> { on: BOOL (default true), posATL?: vec3 (default the
 *    vehicle's current position) }
 *
 * Return Value:
 * Result <HASHMAP> { ok, locked, posATL? } or { ok: false, error: STRING }
 *
 * Example:
 * [{ on: true }] call ace_tacphone_vehicle_fnc_debugHoverLock
 *
 * Public: No
 */

params [["_request", createHashMap]];

// Unlock: stop the lock if one runs. Unlocking without a lock is a plain
// success (the legs unlock in finally blocks that also run after the lock
// already removed itself).
if !(_request getOrDefault ["on", true]) exitWith {
    if (!isNil QGVAR(hoverLockPFH)) then {
        [GVAR(hoverLockPFH)] call CBA_fnc_removePerFrameHandler;
        GVAR(hoverLockPFH) = nil;
    };
    createHashMapFromArray [["ok", true], ["locked", false]]
};

if (isNull player) exitWith {
    createHashMapFromArray [["ok", false], ["error", "no player"]];
};

private _vehicle = vehicle player;
if (_vehicle isEqualTo player) exitWith {
    createHashMapFromArray [["ok", false], ["error", "not in vehicle"]];
};
if (driver _vehicle isNotEqualTo player) exitWith {
    createHashMapFromArray [["ok", false], ["error", "not driver"]];
};

private _posATL = _request getOrDefault ["posATL", getPosATL _vehicle];
if (count _posATL != 3) exitWith {
    createHashMapFromArray [["ok", false], ["error", "bad posATL"]];
};

// Level attitude at the pin point: the current heading flattened; a
// degenerate vertical vector falls back to north.
private _dir = vectorDir _vehicle;
_dir set [2, 0];
_dir = if (_dir vectorDistance [0, 0, 0] < 0.01) then { [1, 0, 0] } else { vectorNormalized _dir };

// A re-lock replaces the previous lock (the legs prepare one vehicle at a
// time and always unlock before the next prepare).
if (!isNil QGVAR(hoverLockPFH)) then {
    [GVAR(hoverLockPFH)] call CBA_fnc_removePerFrameHandler;
    GVAR(hoverLockPFH) = nil;
};

GVAR(hoverLockPFH) = [{
    params ["_args", "_idPFH"];
    _args params ["_vehicle", "_posATL", "_dir"];

    // Gone (deleted, destroyed) or left (dismount, respawn): a stale handle
    // must never outlive its scene, so the lock ends here.
    if (isNull _vehicle || {!alive _vehicle} || {vehicle player isNotEqualTo _vehicle}) exitWith {
        [_idPFH] call CBA_fnc_removePerFrameHandler;
        GVAR(hoverLockPFH) = nil;
    };

    _vehicle setVectorDirAndUp [_dir, [0, 0, 1]];
    _vehicle setPosATL _posATL;
    _vehicle setVelocity [0, 0, 0];
}, 0, [_vehicle, _posATL, _dir]] call CBA_fnc_addPerFrameHandler;

createHashMapFromArray [["ok", true], ["locked", true], ["posATL", _posATL]]