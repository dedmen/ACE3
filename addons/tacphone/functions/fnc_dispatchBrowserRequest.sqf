#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Shared dispatch tail of the TacPhone request processors. Every app
 * processor (the built-in main app and the per-app fnc_processBrowserRequest)
 * builds and compiles its own handler table, then ends with a call to this
 * function, so the handler call and the unknown-command reply are defined in
 * one place.
 *
 * A handler table may carry the reserved key "*" as a default handler: it is
 * called for every command the table does not list (that is how Debug.*
 * prefix combinations are handled). Without it, an unknown command is logged
 * and answered with the standard error reply.
 *
 * Arguments:
 * 0: Handler table <HASHMAP> (command name -> handler code, compiled with compileFinal)
 * 1: Request <HASHMAP> ({ "a": "AppName", "c": "CommandName", ... })
 * 2: Client id <STRING> ("local" for the in-game browser, the websocket connection id otherwise)
 *
 * Return Value:
 * ANY (the handler's return value, or the unknown-command error reply)
 *
 * Example:
 * [handlers, request, "local"] call ace_tacphone_fnc_dispatchBrowserRequest
 *
 * Public: No
 */

params ["_handlers", "_request", "_clientId"];

private _command = _request getOrDefault ["c", ""];

// A non-string command can never match a handler key; answer it like an unknown command.
if (!(_command isEqualType "")) exitWith {
    createHashMapFromArray [["ok", false], ["error", format ["unknown command: %1", _command]]]
};

// `get` returns Nothing for missing keys, so check membership with `in` first.
if (_command in _handlers) exitWith {
    [_request, _clientId, _command] call (_handlers get _command);
};

// Default handler key: a table entry under "*" catches every command the
// table does not list.
if ("*" in _handlers) exitWith {
    [_request, _clientId, _command] call (_handlers get "*");
};

diag_log format ["[TacPhone] Unknown browser command: %1", _command];
createHashMapFromArray [["ok", false], ["error", format ["unknown command: %1", _command]]];
