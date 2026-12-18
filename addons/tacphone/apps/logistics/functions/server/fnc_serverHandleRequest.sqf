#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Server entry point for requests relayed by a client. Validates the command
 * and dispatches to the matching fnc_server* handler. The queue and the roles
 * are server-authoritative, so accepted commands reply {ok, pending} and the
 * result arrives as a push; rejected commands surface as the Error push.
 *
 * Arguments:
 * 0: Request <HASHMAP> ({ "a": "ACE_TacPhone_Logistics", "c": "CreateRequest", ... })
 * 1: Client id <STRING> (page client that sent the request)
 * 2: Sender <OBJECT> (player whose client relayed the request)
 *
 * Return Value:
 * Result <HASHMAP>
 *
 * Example:
 * [createHashMapFromArray [["c", "GetLogisticsState"]], "local", player] call ace_tacphone_Logistics_fnc_serverHandleRequest
 *
 * Public: No
 */

params ["_request", "_clientId", "_sender"];

// Command name for the Error pushes below. Read defensively: the early-exit
// paths may see a request that is not a hashmap at all.
private _command = if (_request isEqualType createHashMap) then { _request getOrDefault ["c", ""] } else { "" };

// Every rejection answers the error AND pushes it, so the web (which only
// sees pushes) can react to its own pending action. The optional requestId
// scopes the push to one request; the reply is {ok: false, error: <message>}.
private _errorPush = {
    params [["_message", ""], ["_requestId", ""]];

    // The requestId is whatever the web payload carried, and a malformed
    // request may carry a hashmap or an array. Coerce it here so the error
    // path itself cannot throw (!= on a non-string aborts the script) - the
    // same normalization serverSetRequestState does on its way in.
    if !(_requestId isEqualType "") then {
        _requestId = "";
    };

    private _push = createHashMapFromArray [
        ["a", LOGISTICS_APP],
        ["c", "Error"],
        ["request", _command],
        ["message", _message]
    ];
    if (_requestId != "") then {
        _push set ["requestId", _requestId];
    };

    // Player-scoped push, no interest gating: interests never reach the
    // server machine, and an early-out would swallow the error on a
    // dedicated server.
    [_push, [_sender]] call FUNC(serverPushAll);
    createHashMapFromArray [["ok", false], ["error", _message]];
};

if (!isServer) exitWith {
    ["Not the server"] call _errorPush
};

if (!(_request isEqualType createHashMap)) exitWith {
    ["Invalid request"] call _errorPush
};

if (isNull _sender) exitWith {
    // The push targets nobody, but the rejected command still pushes like any other.
    ["No player"] call _errorPush
};

private _result = createHashMapFromArray [["ok", false]];

#ifdef __A3_DEBUG__
// Debug commands are opt-in twice: __A3_DEBUG__ here and the mission
// allowDebug setting; the whole block compiles out in release. The gate is
// flat, before the switch, because an `exitWith` inside a case block only
// exits the case (AGENTS/sqf.md) and would lose the specific error.
private _isDebugCommand = _command in ["Debug.CreateTestRequest", "Debug.SetRole", "Debug.Reset"];

if (_isDebugCommand && {!(missionNamespace getVariable ["ace_tacphone_allowDebug", false])}) exitWith {
    // Like every other rejection: answer the error AND push it, so the web
    // (which only sees pushes) gets the specific "debug disabled" message.
    ["debug disabled"] call _errorPush
};
#endif

switch (_command) do {
    case "GetLogisticsState": {
        // Snapshot is scoped to the requesting player; the other pushes stay
        // broadcasts by design.
        [[_sender]] call FUNC(serverPushState);
        _result set ["ok", true];
        _result set ["pending", true];
    };
    case "CreateRequest": {
        _result = [_request, _sender] call FUNC(serverCreateRequest);
    };
    case "SetRequestState": {
        _result = [_request, _sender, "worker"] call FUNC(serverSetRequestState);
    };
    case "CancelRequest": {
        // Cancel goes through the same state-change path as the progress
        // states, so the history entry and the upsert push are identical.
        // A fresh map, never the inbound request: serverSetRequestState
        // reads only requestId, state and at.
        private _cancelRequest = createHashMapFromArray [
            ["requestId", _request getOrDefault ["requestId", ""]],
            ["state", LOGISTICS_STATE_CANCELLED],
            ["at", _request getOrDefault ["at", ""]]
        ];
        _result = [_cancelRequest, _sender, "owner_or_worker"] call FUNC(serverSetRequestState);
    };
    case "SetRole": {
        _result = [_request, _sender, "", ""] call FUNC(serverSetRole);
    };
#ifdef __A3_DEBUG__
    // The allowDebug gate runs flat before the switch, so a debug-off
    // caller gets the "debug disabled" error; the per-function guards in
    // the fnc_debug* files stay as defense in depth for direct calls.
    case "Debug.CreateTestRequest": {
        _result = [_request, _sender] call FUNC(debugCreateTestRequest);
    };
    case "Debug.SetRole": {
        _result = [_request, _sender] call FUNC(debugSetRole);
    };
    case "Debug.Reset": {
        _result = [_request, _sender] call FUNC(debugReset);
    };
#endif
    default {
        _result set ["error", format ["Unknown Logistics command: %1", _command]];
    };
};

// A rejected command answers the error AND pushes it, so the web can react
// to its own pending action. The relay is fire-and-forget (the web only ever
// receives `{ok: true, pending: true}`); the reply stays the handler's own
// _result, the push carries its error text and the requestId when the
// request named one.
if (!(_result getOrDefault ["ok", false])) then {
    [_result getOrDefault ["error", "Request failed"], _request getOrDefault ["requestId", ""]] call _errorPush;
};

_result
