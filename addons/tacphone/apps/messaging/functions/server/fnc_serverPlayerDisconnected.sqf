#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Clears every page client of a disconnected player and broadcasts the
 * resulting offline presence to the players they shared rooms with.
 *
 * Rooms are kept: the player may reconnect and sync them again.
 *
 * Arguments:
 * 0: Disconnected player <OBJECT>
 *
 * Return Value:
 * None
 *
 * Example:
 * [player] call ace_tacphone_Messaging_fnc_serverPlayerDisconnected
 *
 * Public: No
 */

params ["_unit"];

if (!isServer) exitWith {};
if (isNull _unit) exitWith {};

private _uid = getPlayerUID _unit;
if (_uid == "") exitWith {};

// Drop the cached player object so the next lookup rescans allPlayers
// (the player may reconnect later with the same UID).
if (!isNil QGVAR(serverPlayerByUid)) then {
    GVAR(serverPlayerByUid) deleteAt _uid;
};

// Release every binding of the gone player; the reconnect binds fresh client ids.
{
    GVAR(serverClientUid) deleteAt _x;
} forEach (keys (GVAR(serverPlayerClients) getOrDefault [_uid, createHashMap]));

GVAR(serverPlayerClients) deleteAt _uid;

[_uid] call FUNC(serverUpdatePresence);

// The recomputed offline value drops with the clients; FUNC(getPresence)
// already defaults missing entries to offline.
GVAR(serverPlayerPresence) deleteAt _uid;
