// This file is only for use within ACE, you would not use this when creating 3rd party apps in stand-alone PBO's

// Root TacPhone macros (ACE_TACPHONE_REQUIRE_DEBUG and friends). Included
// before the app-level component so the app's APPNAME/COMPONENT_BEAUTIFIED
// below still win over the root's defaults.
#include "..\..\script_component.hpp"

#define APPNAME Map
#define COMPONENT_BEAUTIFIED Tacphone App Map

#include "..\script_component.hpp"

// Information interest that makes the game push marker updates to the interested clients
#define INTEREST_MARKERS "ACE_TacPhone_Map.markers"

// Information interest that makes the game push per-frame GPS updates to the interested clients
#define INTEREST_GPS "ACE_TacPhone_Map.gps"

// Default seconds between two GPS.Update pushes while the interest is held.
// The "gpsUpdateRate" Map option overrides it at runtime (see fnc_setGpsUpdateRate).
#define GPS_UPDATE_INTERVAL 0.1

// Most positions one GetTerrainHeight request may carry. The web side mirrors
// it as MAX_TERRAIN_HEIGHT_POINTS (change both when the cap moves).
#define TERRAIN_HEIGHT_MAX_POINTS 1024
