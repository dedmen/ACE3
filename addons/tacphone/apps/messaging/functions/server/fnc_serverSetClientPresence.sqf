#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Registers or updates one page client of a player on the server and recomputes
 * the player's effective presence. The first registration binds the client id
 * to this uid (first-wins); disconnects release the binding again, so a
 * reconnecting player can bind a fresh client id.
 *
 * Arguments:
 * 0: Player <OBJECT>
 * 1: Page client id <STRING>
 * 2: Client visible <BOOL>
 *
 * Return Value:
 * None
 *
 * Example:
 * [player, "local", true] call ace_tacphone_Messaging_fnc_serverSetClientPresence
 *
 * Public: No
 */

params ["_sender", "_clientId", "_visible"];

if (!isServer) exitWith {};
if (isNull _sender) exitWith {};

private _uid = getPlayerUID _sender;
if (_uid == "") exitWith {};

// First-wins binding; "local" is the per-machine in-game page and is never bound.
if (_clientId != "local" && {(GVAR(serverClientUid) getOrDefault [_clientId, ""]) == ""}) then {
    GVAR(serverClientUid) set [_clientId, _uid];
};

private _clients = GVAR(serverPlayerClients) getOrDefaultCall [_uid, {createHashMap}, true];
_clients set [_clientId, _visible];

[_uid] call FUNC(serverUpdatePresence);
