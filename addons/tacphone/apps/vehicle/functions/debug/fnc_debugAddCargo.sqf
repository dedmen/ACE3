#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Debug helper for the live cargo test suite: loads a test crate into the
 * player's vehicle through the cargo addon's own load function
 * (`ace_cargo_fnc_loadItem`), so the ace_cargoAdded/ace_cargoLoaded events
 * fire and the Vehicle.Cargo push follows naturally. The addon's
 * stability gate is lifted for the call: it refuses anything above 3 m ASL,
 * and the test scene is a runway strip, so the gated path would load nothing
 * while still reporting success.
 *
 * Arguments:
 * 0: Class <STRING> (optional, default "B_supplyCrate_F"; "RoadCone_F" is
 *    size 1, the fast 2.5 s drop of the live tests)
 *
 * Return Value:
 * Result <HASHMAP> { ok, class } or { ok: false, error: STRING }
 *
 * Example:
 * ["RoadCone_F"] call ace_tacphone_vehicle_fnc_debugAddCargo
 *
 * Public: No
 */

params [["_class", ""]];

if (_class == "") then {
    _class = "B_supplyCrate_F";
};

if (isNull player) exitWith {
    createHashMapFromArray [["ok", false], ["error", "no player"]];
};

private _vehicle = vehicle player;
if (_vehicle isEqualTo player) exitWith {
    createHashMapFromArray [["ok", false], ["error", "not in vehicle"]];
};
// Driver gate like Debug.ApplyFlight
if (driver _vehicle isNotEqualTo player) exitWith {
    createHashMapFromArray [["ok", false], ["error", "not driver"]];
};

// The cargo addon's own load path, with its stability gate lifted. The gate
// refuses anything above 3 m ASL or moving over 1 m/s, and the test scene is
// a runway strip (17.8 m ASL on Altis), so the gated path loads nothing while
// still answering ok - the suite then waits 15 s for a push that can never
// come. loadItem fires ace_cargoLoaded itself, so the Vehicle.Cargo push
// follows exactly as before.
private _loaded = [_class, _vehicle, true] call ace_cargo_fnc_loadItem;

if (!_loaded) exitWith {
    createHashMapFromArray [["ok", false], ["error", "the cargo addon refused the load"]]
};

createHashMapFromArray [["ok", true], ["class", _class]]
