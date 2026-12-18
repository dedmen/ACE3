#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Shared frame of the radio setters: resolve the radio by id, run one TFAR
 * setter, commit the revision, re-assemble and push the state, and reply
 * { ok, radios, revision } ({ ok: false, error: "radioGone" } when the radio
 * is gone). Per-command validation (e.g. the channel range) stays in the
 * caller.
 *
 * Arguments:
 * 0: Radio id <STRING>
 * 1: [SW, LR] TFAR setter pair <ARRAY> (selected by the handle type)
 * 2: Arguments after the radio handle <ARRAY>
 * 3: Optional apply code <CODE> (receives [radio, func], returns FALSE when
 *    nothing was written, which leaves the revision untouched; no code means
 *    "always write")
 *
 * Return Value:
 * Reply <HASHMAP> ({ ok, radios, revision } on success, { ok: false, error } otherwise)
 *
 * Example:
 * ["tf_anprc152", [TFAR_fnc_setSwVolume, TFAR_fnc_setLrVolume], [7]] call ace_tacphone_radio_fnc_setRadioProperty
 *
 * Public: No
 */

params [
    ["_radioId", ""],
    ["_funcPair", []],
    ["_args", []],
    ["_apply", nil]
];

private _radio = [_radioId] call FUNC(getRadioById);
if (isNil "_radio") exitWith {
    createHashMapFromArray [["ok", false], ["error", "radioGone"]];
};

private _func = _funcPair select (_radio isEqualType []);

private _applied = true;
if (isNil "_apply") then {
    ([_radio] + _args) call _func;
} else {
    _applied = [_radio, _func] call _apply;
};

if (_applied) then {
    call FUNC(commitRevision);
};

private _snapshot = [] call FUNC(assembleAllRadios);
private _result = createHashMapFromArray [
    ["ok", true],
    ["radios", _snapshot get "radios"],
    ["revision", _snapshot get "revision"]
];

call FUNC(pushRadioState);

_result
