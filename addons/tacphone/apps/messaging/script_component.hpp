// This file is only for use within ACE, you would not use this when creating 3rd party apps in stand-alone PBO's

#define APPNAME Messaging
#define COMPONENT_BEAUTIFIED Tacphone App Messaging

#include "..\script_component.hpp"

// Root Tacphone display modes. They cannot be read from the root
// script_component.hpp here, because that file redefines COMPONENT.
#define MESSAGING_DISPLAY_MODE_CLOSED 0
#define MESSAGING_DISPLAY_MODE_HUD 1
#define MESSAGING_DISPLAY_MODE_DIALOG 2
#define MESSAGING_DISPLAY_MODE_HIDDEN 3

// Presence values, matching ChatPresence in MessagingApp/src/api.ts.
#define MESSAGING_PRESENCE_AVAILABLE "available"
#define MESSAGING_PRESENCE_MINIMIZED "minimized"
#define MESSAGING_PRESENCE_OFFLINE "offline"

// Routing key of every request and push. Matches MESSAGING_APP_NAME.
#define MESSAGING_APP "Messaging"

// Number of messages per ChatState.Room chunk.
#define MESSAGING_SYNC_CHUNK_SIZE 100

// Newest messages kept per room; older ones are trimmed silently at append time.
#define MESSAGING_MAX_ROOM_MESSAGES 500

// Chat object kind used for room invites carried by a normal chat message.
// The payload is { roomId, roomName, inviteKey }.
#define MESSAGING_INVITE_OBJECT_KIND "messaging.room_invite"
#define MESSAGING_INVITE_OBJECT_VERSION 1

// Server-side caps for incoming messages. The web client self-limits encoded
// objects to 96 KiB per message (MessagingApp/src/objectCodec.ts); the caps
// sit above that so legitimate traffic never trips them.
#define MESSAGING_MAX_MESSAGE_CONTENT 20000
#define MESSAGING_MAX_MESSAGE_OBJECTS 16
#define MESSAGING_MAX_OBJECTS_SIZE 196608

// Persistence scaffolding (disabled). See fnc_serverExportState.
#define MESSAGING_PERSISTENCE_KEY "ace_tacphone_messaging_state"
#define MESSAGING_PERSISTENCE_VERSION 1

// Request-handler guards, inlined at the call site.

// Exits the handler with {ok: false, error: "No player"} when the request
// sender is not a valid unit.
#define REQUIRE_SENDER(_sender) \
    if (isNull (_sender)) exitWith { createHashMapFromArray [["ok", false], ["error", "No player"]] }

// Loads the room record for _roomId into _record and exits the handler with
// {ok: false, error: _label} when the room does not exist.
//
// Assigns without `private`: a `private` here would re-scope the variable
// when the macro is used inside an if/then block, hiding the real room
// record from the code after the block. Callers declare the variable.
#define ROOM_OR_ERROR(_record, _roomId, _label) \
    _record = GVAR(serverRooms) getOrDefault [_roomId, createHashMap]; \
    if (count _record == 0) exitWith { createHashMapFromArray [["ok", false], ["error", _label]] }
