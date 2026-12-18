#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Sets the volume of a radio (0..10, validated by the web before sending).
 *
 * Arguments:
 * 0: Radio id <STRING>
 * 1: Volume <NUMBER> (0..10)
 *
 * Return Value:
 * Reply <HASHMAP> ({ ok, radios, revision } on success, { ok: false, error } otherwise)
 *
 * Example:
 * ["tf_anprc152", 7] call ace_tacphone_radio_fnc_setVolume
 *
 * Public: No
 */

params [["_radioId", ""], ["_volume", 0]];

[
    _radioId,
    [TFAR_fnc_setSwVolume, TFAR_fnc_setLrVolume],
    [_volume]
] call FUNC(setRadioProperty);
