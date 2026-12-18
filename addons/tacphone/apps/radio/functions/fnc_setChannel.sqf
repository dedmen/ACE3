#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Sets the main or additional channel of a radio.
 * Protocol channels are 1..8; the TFAR setters use the base one lower.
 *
 * Arguments:
 * 0: Radio id <STRING>
 * 1: The main channel <BOOL> (false for the additional one)
 * 2: Channel <NUMBER> (1..8)
 *
 * Return Value:
 * Reply <HASHMAP> ({ ok, radios, revision } on success, { ok: false, error } otherwise)
 *
 * Example:
 * ["tf_anprc152", true, 3] call ace_tacphone_radio_fnc_setChannel
 *
 * Public: No
 */

params [["_radioId", ""], ["_isMain", true], ["_channel", 1]];

if (_channel < 1 || {_channel > RADIO_CHANNEL_COUNT}) exitWith {
    createHashMapFromArray [["ok", false], ["error", "badChannel"]];
};

// Protocol 1..8 -> TFAR base
[
    _radioId,
    [[TFAR_fnc_setAdditionalSwChannel, TFAR_fnc_setAdditionalLrChannel],
        [TFAR_fnc_setSwChannel, TFAR_fnc_setLrChannel]] select _isMain,
    [_channel - 1]
] call FUNC(setRadioProperty);
