#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Validates and appends a new message to a room, assigns the server message id
 * and timestamp, and pushes Message.New to the participants. The push contains
 * the clientMessageId of the request so the page can reconcile its optimistic
 * message.
 *
 * Arguments:
 * 0: Request <HASHMAP> ({ "c": "SendMessage", "roomId": "", "clientMessageId": "", "content": "", "objects": [] })
 * 1: Sender <OBJECT> (player sending the message)
 *
 * Return Value:
 * Result <HASHMAP> ({ok, roomId, messageId})
 *
 * Example:
 * [_request, player] call ace_tacphone_Messaging_fnc_serverHandleNewMessage
 *
 * Public: No
 */

params ["_request", "_sender"];

REQUIRE_SENDER(_sender);

private _roomId = _request getOrDefault ["roomId", ""];
private _record = createHashMap;
ROOM_OR_ERROR(_record,_roomId,"Room not found");

private _uid = getPlayerUID _sender;

if (!(_uid in (_record get "participants"))) exitWith {
    createHashMapFromArray [["ok", false], ["error", "Not a room member"]]
};

private _content = _request getOrDefault ["content", ""];
private _objects = _request getOrDefault ["objects", []];

// The server is the only authority for size: a page (hostile or buggy) must
// not be able to grow the in-memory record and every participant's push
// payload unboundedly. Types are the web's to validate; only the caps are
// checked here. The web client self-limits below them, so legitimate traffic
// never trips them.
if (count _content > MESSAGING_MAX_MESSAGE_CONTENT) exitWith {
    createHashMapFromArray [["ok", false], ["error", "Message content too long"]]
};

if (count _objects > MESSAGING_MAX_MESSAGE_OBJECTS || {count str _objects > MESSAGING_MAX_OBJECTS_SIZE}) exitWith {
    createHashMapFromArray [["ok", false], ["error", "Message objects too large"]]
};

if (_content == "" && {count _objects == 0}) exitWith {
    createHashMapFromArray [["ok", false], ["error", "Empty message"]]
};

private _messageData = createHashMapFromArray [
    ["id", ["msg:"] call FUNC(generateId)],
    ["roomId", _roomId],
    ["content", _content],
    ["objects", _objects]
];

private _clientMessageId = _request getOrDefault ["clientMessageId", ""];
if (_clientMessageId != "") then {
    _messageData set ["clientMessageId", _clientMessageId];
};

private _message = [_messageData, _sender] call FUNC(assembleMessage);

private _messages = _record get "messages";
_messages pushBack _message;
// Silent oldest-first trim past the cap; the web side reconciles by message id.
while {count _messages > MESSAGING_MAX_ROOM_MESSAGES} do {
    _messages deleteAt 0;
};
[_message, _record] call FUNC(serverPushMessage);

createHashMapFromArray [
    ["ok", true],
    ["roomId", _roomId],
    ["messageId", _message get "id"]
]
