#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Forwards a message to an existing room or to a new room, keeping its content
 * and objects and adding the forwarded-origin header. The forwarding player
 * becomes the sender of the new message; the original sender and group are kept
 * in the forwarded header.
 *
 * Arguments:
 * 0: Request <HASHMAP> ({ "c": "ForwardMessage", "sourceRoomId": "", "messageId": "", "targetRoomId": "", "newRoom": {} })
 * 1: Sender <OBJECT> (player forwarding the message)
 *
 * Return Value:
 * Result <HASHMAP> ({ok, roomId, messageId})
 *
 * Example:
 * [_request, player] call ace_tacphone_Messaging_fnc_serverForwardMessage
 *
 * Public: No
 */

params ["_request", "_sender"];

REQUIRE_SENDER(_sender);

private _sourceRoomId = _request getOrDefault ["sourceRoomId", ""];
private _sourceRecord = createHashMap;
ROOM_OR_ERROR(_sourceRecord,_sourceRoomId,"Source room not found");

private _uid = getPlayerUID _sender;

if (!(_uid in (_sourceRecord get "participants"))) exitWith {
    createHashMapFromArray [["ok", false], ["error", "Not a member of the source room"]]
};

private _messageId = _request getOrDefault ["messageId", ""];
private _original = createHashMap;

{
    if ((_x getOrDefault ["id", ""]) == _messageId) exitWith {
        _original = _x;
    };
} forEach (_sourceRecord get "messages");

if (count _original == 0) exitWith {
    createHashMapFromArray [["ok", false], ["error", "Message not found"]]
};

private _targetRoomId = _request getOrDefault ["targetRoomId", ""];
private _targetRecord = createHashMap;
private _newRoom = _request getOrDefault ["newRoom", createHashMap];
private _createError = createHashMap;

// Guards stay top-level: a nested exitWith would only leave its branch (see FUNC(serverRemoveParticipants)).
if (_targetRoomId == "" && {count _newRoom == 0}) exitWith {
    createHashMapFromArray [["ok", false], ["error", "No target room"]]
};

if (_targetRoomId == "") then {
    private _createResult = [createHashMapFromArray [
        ["c", "CreateRoom"],
        ["room", _newRoom]
    ], _sender] call FUNC(serverCreateRoom);

    if (!(_createResult getOrDefault ["ok", false])) then {
        _createError = _createResult;
    } else {
        _targetRoomId = _createResult getOrDefault ["roomId", ""];
    };
};

if (count _createError > 0) exitWith {
    _createError
};

ROOM_OR_ERROR(_targetRecord,_targetRoomId,"Target room not found");

if (!(_uid in (_targetRecord get "participants"))) exitWith {
    createHashMapFromArray [["ok", false], ["error", "Not a member of the target room"]]
};

private _forwarded = createHashMapFromArray [
    ["roomId", _sourceRoomId],
    ["roomName", _sourceRecord getOrDefault ["name", ""]],
    ["senderUid", _original getOrDefault ["senderUid", ""]],
    ["senderName", _original getOrDefault ["senderName", ""]],
    ["timestamp", _original getOrDefault ["timestamp", 0]]
];

private _originalGroupName = _original getOrDefault ["senderGroupName", ""];
if (_originalGroupName != "") then {
    _forwarded set ["senderGroupName", _originalGroupName];
};

private _messageData = createHashMapFromArray [
    ["id", ["msg:"] call FUNC(generateId)],
    ["roomId", _targetRoomId],
    ["content", _original getOrDefault ["content", ""]],
    ["objects", _original getOrDefault ["objects", []]],
    ["forwarded", _forwarded]
];

private _message = [_messageData, _sender] call FUNC(assembleMessage);

private _messages = _targetRecord get "messages";
_messages pushBack _message;
// Silent oldest-first trim past the cap; the web side reconciles by message id.
while {count _messages > MESSAGING_MAX_ROOM_MESSAGES} do {
    _messages deleteAt 0;
};
[_message, _targetRecord] call FUNC(serverPushMessage);

createHashMapFromArray [
    ["ok", true],
    ["roomId", _targetRoomId],
    ["messageId", _message get "id"]
]
