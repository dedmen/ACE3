#include "..\..\script_component.hpp"
/*
 * Author: Dedmen
 * Debug helper for the live vehicle test suite: parks a test helicopter on a
 * landing strip and seats the player plus an AI copilot, so
 * every seat (driver, copilot, on foot) can be exercised automatically.
 * Repeated calls clean up the previous test helicopter and copilot first.
 *
 * Arguments:
 * 0: Seat <STRING> (optional, default "driver") "driver", "gunner" or "onfoot"
 * 1: Class <STRING> (optional, default "B_Heli_Light_01_dynamicLoadout_F")
 *
 * Return Value:
 * Result <HASHMAP> { ok, class, vehicle (netId), seat, copilot (netId) }
 * or { ok: false, error: STRING }
 *
 * Example:
 * ["driver", ""] call ace_tacphone_Vehicle_fnc_debugPrepareVehicle
 *
 * Public: No
 */

params [["_seat", "driver"], ["_class", ""]];

_seat = toLower _seat;

if (isNull player) exitWith {
    createHashMapFromArray [["ok", false], ["error", "no player"]];
};

if (_seat != "driver" && {_seat != "gunner"} && {_seat != "onfoot"}) exitWith {
    createHashMapFromArray [["ok", false], ["error", format ["unknown seat: %1", _seat]]];
};

// Resolve the helicopter class, with a config scan as fallback.
if (_class == "") then {
    _class = "B_Heli_Light_01_dynamicLoadout_F";
};
if (!isClass (configFile >> "CfgVehicles" >> _class)) then {
    private _helis = ("true" configClasses (configFile >> "CfgVehicles")) select {
        getNumber (_x >> "scope") == 2
        // isKindOf takes no Config left operand: compare class names instead.
        && {(configName _x) isKindOf "Helicopter"}
    };
    _class = if (_helis isNotEqualTo []) then { configName (_helis select 0) } else { "" };
};

if (_class == "") exitWith {
    createHashMapFromArray [["ok", false], ["error", "no helicopter class available"]];
};

// The copilot seat is the helicopter's first turret.
private _hasCopilotSeat =
    (count ("true" configClasses (configFile >> "CfgVehicles" >> _class >> "turrets"))) > 0;

if (_seat == "gunner" && {!_hasCopilotSeat}) exitWith {
    createHashMapFromArray [["ok", false], ["error", format ["%1 has no copilot seat", _class]]];
};

private _aiClass = "B_Helipilot_F";
if (!isClass (configFile >> "CfgVehicles" >> _aiClass)) then {
    _aiClass = "";
};

if (_seat == "gunner" && {_aiClass == ""}) exitWith {
    createHashMapFromArray [["ok", false], ["error", "no AI copilot class available for the copilot seat test"]];
};

// The player must be on foot before the scene is rebuilt. The GetOut action
// (not moveOut) is used so the engine runs a real dismount, the same way a
// key press would.
if (vehicle player isNotEqualTo player) then {
    player action ["GetOut", vehicle player];
    private _outWait = 30;
    waitUntil {
        (vehicle player isEqualTo player) || {
            _outWait = _outWait - 0.1;
            _outWait <= 0
        };
    };
    if (vehicle player isNotEqualTo player) exitWith {
        createHashMapFromArray [["ok", false], ["error", "could not get the player out of the current vehicle"]];
    };
};

// Remove the test helicopter and copilot from the previous run.
if (!isNil QGVAR(debugTestVehicle)) then {
    private _oldHeli = GVAR(debugTestVehicle) param [0, objNull];
    private _oldCopilot = GVAR(debugTestVehicle) param [1, objNull];

    if (!isNull _oldCopilot && {vehicle _oldCopilot isNotEqualTo _oldCopilot}) then {
        moveOut _oldCopilot;
    };
    if (!isNull _oldHeli) then {
        deleteVehicle _oldHeli;
    };
    if (!isNull _oldCopilot) then {
        deleteVehicle _oldCopilot;
    };
    GVAR(debugTestVehicle) = objNull;
};

// Build the scene on a landing strip, never on whatever ground happens to be
// near the player. findEmptyPosition around a hillside returns a sloped pad,
// the helicopter spawns intersecting it, takes collision damage and is
// destroyed before any scenario can use it - which also poisons every later
// suite that reuses the prepared vehicle. CfgWorlds names the strips
// (ilsPosition for the ILS-equipped field, Names for the rest) and a runway is
// flat by construction.
//
// The player is teleported to the strip too: ground onto ground onto firm
// terrain. That is not what the old "never move the player" rule guarded
// against, which was a teleport mid-fall or mid-boarding.
private _cfgWorld = configFile >> "CfgWorlds" >> worldName;
private _ilsPos = getArray (_cfgWorld >> "ilsPosition");
private _stripPos = [];

if ((count _ilsPos) >= 2) then {
    _stripPos = [_ilsPos select 0, _ilsPos select 1, getTerrainHeightASL _ilsPos];
};

// No ILS field on this world: fall back to the nearest named airfield.
if (_stripPos isEqualTo []) then {
    private _names = _cfgWorld >> "Names";
    private _playerPos = getPosASL player;
    private _best = [];
    private _bestDist = 1e9;

    for [{ private _i = 0 }, { _i < count _names }, { _i = _i + 1 }] do {
        private _cls = _names select _i;

        if (isClass _cls) then {
            private _label = toLower (getText (_cls >> "name"));
            private _pos = getArray (_cls >> "position");
            private _isStrip =
                _label find "airport" != -1
                || {_label find "airstrip" != -1}
                || {_label find "airfield" != -1}
                || {_label find "airbase" != -1}
                || {_label find "air base" != -1}
                || {_label find "air station" != -1};

            if (_isStrip && {(count _pos) >= 2}) then {
                private _candidate = [_pos select 0, _pos select 1, getTerrainHeightASL _pos];
                private _dist = _candidate distance2D _playerPos;

                if (_dist < _bestDist) then {
                    _bestDist = _dist;
                    _best = _candidate;
                };
            };
        };
    };

    _stripPos = _best;
};

// Last resort, so a world with no strip at all still runs: the old behaviour.
if (_stripPos isEqualTo []) then {
    private _origin = getPosASL player;
    _stripPos = _origin findEmptyPosition [15, 100, _class];

    if (typeName _stripPos != "ARRAY" || {count _stripPos < 3}) then {
        _stripPos = _origin findEmptyPosition [20, 500, _class];
    };
};

if (typeName _stripPos != "ARRAY" || {count _stripPos < 3}) exitWith {
    createHashMapFromArray [["ok", false], ["error", "no landing strip or empty position for the helicopter"]];
};

// A strip carries parked aircraft: nudge to a clear spot that is still on it.
private _pad = _stripPos findEmptyPosition [10, 150, _class];

if (typeName _pad != "ARRAY" || {count _pad < 3}) then {
    _pad = _stripPos;
};

// findEmptyPosition does not return a usable altitude (it zeroes z), so take
// the surface height from the terrain: spawning at the returned z would bury
// the helicopter under the runway.
private _pad2D = _pad select [0, 2];
private _padAsl = [_pad2D select 0, _pad2D select 1, getTerrainHeightASL _pad2D];

private _heli = createVehicle [_class, _padAsl, [], 0, "NONE"];
// A hair of clearance so the skids do not start inside the surface.
_heli setPosASL (_padAsl vectorAdd [0, 0, 0.3]);
// Settle the spawn: a moveIn* issued in the same frame as a createVehicle
// is silently ignored (the copilot seating below relies on the same).
sleep 0.5;

// Put the player on the ground beside the helicopter; GetInDriver needs them a
// couple of metres from the seat. Teleport, not walk: the strip can be several
// kilometres away and a walk would time out. getPos' Z is surface-relative, so
// the height comes from the terrain; a hair above it keeps the player from
// sinking into the runway.
private _standAt = _heli getPos [2.5, 90];
player setPosASL [
    _standAt select 0,
    _standAt select 1,
    (getTerrainHeightASL _standAt) + 0.2
];

private _copilot = objNull;
if (_aiClass != "") then {
    // createVehicle makes an empty object; a unit needs a group.
    private _sideIndex = getNumber (configFile >> "CfgVehicles" >> _aiClass >> "side");
    private _aiSide = [east, west, independent, civilian] select _sideIndex;
    private _copilotGroup = createGroup _aiSide;
    _copilot = _copilotGroup createUnit [
        _aiClass,
        _heli getRelPos [2.5, -90],
        [],
        0,
        "NONE"
    ];
};

// moveIn* commands take the unit as the left operand (unit moveInDriver vehicle).
// A unit issued a moveIn* in the same frames as its createVehicle is silently
// ignored, so settle the copilot first. Its seating is best-effort: the live
// tests never assert on the copilot's seat.
if (!isNull _copilot) then {
    _copilot setPosATL (_heli getRelPos [2.5, -90]);
    sleep 0.3;
    if (_hasCopilotSeat) then {
        private _turret = (allTurrets _heli) select 0;
        if (_seat == "gunner") then {
            _copilot moveInDriver _heli;
        } else {
            _copilot moveInTurret [_heli, _turret];
        };
    };
};

// Stash the scene before any wait or exitWith: a failed run must still be
// deletable by the next call's cleanup.
GVAR(debugTestVehicle) = [_heli, _copilot];

// The player boards with the GetInXXXX actions (not moveIn*): the action
// runs a real boarding, the way a key press would, so the game's vehicle
// events and the phone UI see an authentic change.
if (_seat == "driver") then {
    player action ["GetInDriver", _heli];
} else {
    if (_seat == "gunner") then {
        // GetInGunner finds no seat on this vehicle class; the copilot seat
        // is the first turret, so the player boards it by turret path.
        player action ["GetInTurret", _heli, (allTurrets _heli) select 0];
    };
};

// Wait until the seating actually happened: the player's vehicle must be this
// helicopter. On foot, vehicle player is the player itself, and a stale link
// to the deleted previous vehicle must not count either. The GetIn action
// runs a boarding animation, so allow for it.
if (_seat != "onfoot") then {
    private _seatWait = 30;
    waitUntil {
        private _seated = (vehicle player isEqualTo _heli)
            && {if (_seat == "driver") then { driver _heli isEqualTo player } else { true }};
        _seated || {
            _seatWait = _seatWait - 0.1;
            _seatWait <= 0
        };
    };
    if (_seatWait <= 0) exitWith {
        createHashMapFromArray [["ok", false], ["error", format ["the player did not reach the %1 seat", _seat]]];
    };

    // The seat must hold: a reverted boarding clears the parent again without
    // firing any GetOut event.
    sleep 0.5;
    if (vehicle player isNotEqualTo _heli) exitWith {
        createHashMapFromArray [["ok", false], ["error", format ["the player was unseated from the %1 seat", _seat]]];
    };
};

createHashMapFromArray [
    ["ok", true],
    ["class", typeOf _heli],
    ["vehicle", netId _heli],
    ["seat", _seat],
    ["copilot", if (isNull _copilot) then { "" } else { netId _copilot }]
]
