// This file is only for use within ACE, you would not use this when creating 3rd party apps in stand-alone PBO's

// Root TacPhone macros (ACE_TACPHONE_REQUIRE_DEBUG and friends). Included
// before the app-level component so the app's APPNAME/COMPONENT_BEAUTIFIED
// below still win over the root's defaults.
#include "..\..\script_component.hpp"

#define APPNAME Radio
#define COMPONENT_BEAUTIFIED Tacphone App Radio

#include "..\script_component.hpp"

// Information interest that makes the game push radio state to the interested clients
#define INTEREST_RADIOS "ACE_TacPhone_Radio.radios"

// Seconds without a keepalive before the watchdog ends a transmission.
// Shipped to the web as `keepaliveSec` in the Radio.State and GetState
// payloads; the PTT machine derives its millisecond timeout from it, so this
// is the single source of the timeout.
#define TX_KEEPALIVE_TIMEOUT 6

// Seconds between two watchdog ticks while a transmission is active
#define TX_WATCHDOG_INTERVAL 0.5

// Lifetime of the parked self-tangent guard in seconds. Long enough for a
// frame hitch to deliver the self-event (a slip only costs one keepalive
// nack), short enough that a real in-game PTT release is never swallowed by
// a stale entry.
#define SELF_TANGENT_WINDOW 5

// Seconds between two kit re-enumerations in the watchdog; a shorter check
// cadence than TX_WATCHDOG_INTERVAL would cost a full TFAR radios list per
// tick while a transmission is active.
#define RADIO_IDS_CACHE_TTL 2

// Number of channels of every TFAR radio. The web derives the channel strip
// and its clamps from the `channels` field of the radio state, so a change
// here must land together with the web mirror.
#define RADIO_CHANNEL_COUNT 8

// Per-client requested state push floor, in milliseconds. The default and the
// bounds mirror PUSH_MS in websource/ACE_TacPhone_Radio/src/RadioOptions.ts;
// change both.
#define PUSH_MS_DEFAULT 250
#define PUSH_MS_MIN 100
#define PUSH_MS_MAX 2000
