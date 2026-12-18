#define COMPONENT tacphone
#define COMPONENT_BEAUTIFIED Tacphone
#include "\z\ace\addons\main\script_mod.hpp"

// #define DEBUG_MODE_FULL
// #define DISABLE_COMPILE_CACHE
// #define ENABLE_PERFORMANCE_COUNTERS

#ifdef DEBUG_ENABLED_TACPHONE
    #define DEBUG_MODE_FULL
#endif

#ifdef DEBUG_SETTINGS_TACPHONE
    #define DEBUG_SETTINGS DEBUG_SETTINGS_TACPHONE
#endif

#include "\z\ace\addons\main\script_macros.hpp"

#define PHONE_WIDTH 1.5
#define PHONE_HEIGHT 1

// data\tx\phone_bg_ca.paa is a 1024x1024 texture with a transparent background.
// The visible phone body spans the full width and the vertical band y=257..747 (491px, aspect 2.0855:1).
// The UI has to be placed inside that band, and the texture must never be stretched.
#define TACPHONE_BG_BODY_TOP (257 / 1024)
#define TACPHONE_BG_BODY_HEIGHT (491 / 1024)
#define TACPHONE_BG_BODY_ASPECT (1024 / 491)

// Default width of the HUD element in layout grid units (must match the CfgUIGrids preset)
#define TACPHONE_DEFAULT_W (20 * (((safeZoneW / safeZoneH) min 1.2) / 40))

#define DISPLAY_MODE_CLOSED 0
#define DISPLAY_MODE_HUD 1
#define DISPLAY_MODE_DIALOG 2
#define DISPLAY_MODE_HIDDEN 3

#define TACPHONE_DEVICE_ITEMS ["ACE_Tacphone"]
#define TACPHONE_HAS_DEVICE ((((ACE_player call EFUNC(common,uniqueItems))) findIf {_x in TACPHONE_DEVICE_ITEMS}) != -1)

#define IDC_TACPHONE_APP 1337
#define IDC_TACPHONE_BACKGROUND 1338

// In-game (non-phone) notification limits for the Notify.Show main command.
#define NOTIFY_WINDOW_SECONDS 10
#define NOTIFY_MAX_PER_WINDOW 5
#define NOTIFY_TITLE_MAX 64
#define NOTIFY_BODY_MAX 160

// Guard for the test-only Debug.* bridges: the server-controlled
// "Allow debug mode" setting must be on. Use it as a flat top-level statement
// of a handler block; it exits the block with the standard error reply.
#define ACE_TACPHONE_REQUIRE_DEBUG \
    if (!(missionNamespace getVariable ["ace_tacphone_allowDebug", false])) exitWith { \
        createHashMapFromArray [["ok", false], ["error", "debug mode is disabled"]]; \
    }

// Guard for commands that may only run from the in-game page. Paired peers are
// fully trusted, so this is a per-command opt-in against unpaired LAN/debug
// clients. Requires _clientId in scope; exits the enclosing block with the
// standard error reply.
#define ACE_TACPHONE_LOCAL_ONLY \
    if (_clientId != "local") exitWith { \
        createHashMapFromArray [["ok", false], ["error", "forbidden"]]; \
    }

// Cheap early-out for push functions: nobody holds the given interest, so
// nothing may be assembled or broadcast. Use it as a flat top-level statement
// of the push body, before any data assembly.
#define ACE_TACPHONE_REQUIRE_INTEREST(interest) \
    if (([interest] call EFUNC(tacphone,getInterestClients)) isEqualTo []) exitWith {}
