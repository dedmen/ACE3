#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Per-frame GPS update, running at GPS_UPDATE_INTERVAL while a client holds INTEREST_GPS.
 * Pushes the local player position, view and movement to the phones that show the GPS.
 *
 * Arguments:
 * 0: PFH arguments <ARRAY> (unused)
 * 1: PFH handle <NUMBER> (unused)
 *
 * Return Value:
 * None
 *
 * Example:
 * [] call ace_tacphone_Map_fnc_onGpsUpdate
 *
 * Public: No
 */

params ["_args", "_handle"];

ACE_TACPHONE_REQUIRE_INTEREST(INTEREST_GPS);
if (isNull player) exitWith {};

// The GetInMan/GetOutMan handlers are installed once by FUNC(onInterestChanged);
// the engine transfers them to a respawned unit, so never re-arm here (double-fire).

private _update = createHashMap;
_update set ["a", "ACE_TacPhone_Map"];
_update set ["c", "GPS.Update"];
_update set ["position", getPos player];
_update set ["view", getCameraViewDirection player];
_update set ["direction", getDir player];
_update set ["speed", speed player]; // km/h, used for the speed based zoom
_update set ["velocity", velocity player]; // m/s, used for ETA and route progress
// Current push interval in seconds; the web reads it to offer the rate the
// game actually uses (the gpsUpdateRate option default mirrors the game
// value until the user overrides it).
_update set ["interval", missionNamespace getVariable [QGVAR(gpsUpdateInterval), GPS_UPDATE_INTERVAL]];

[_update] call EFUNC(tacphone,sendCommandToPhone);
