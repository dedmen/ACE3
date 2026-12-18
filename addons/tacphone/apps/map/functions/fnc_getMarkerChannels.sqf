#include "..\script_component.hpp"
/*
 * Author: Dedmen
 * Collects the marker channels available to the Web UI.
 *
 * Standard channels 0..5 are always returned. Custom channels are returned only
 * when radioChannelInfo reports them as in use, with their real label. The
 * third entry is the mapMarkers flag from channelEnabled (Arma 3 2.22+).
 *
 * Return Value:
 * ARRAY of [id, label, mapMarkersEnabled]
 *
 * Public: No
 */

private _channels = [];
private _standardLabels = ["Global", "Side", "Command", "Group", "Vehicle", "Direct"];

{
    private _enabled = channelEnabled _x;
    _channels pushBack [_x, _standardLabels select _x, (_enabled param [2, true])];
} forEach [0, 1, 2, 3, 4, 5];

// The option list returns the in-use channels in radio-id order (ids are
// dense, nothing deletes one) and carries no id of its own, so each entry is
// mapped back with BIS_fnc_radioChannelIDToChannelNum; per-id probes are not
// an option because radioChannelInfo clamps out-of-range ids instead of failing.
private _inUseChannels = radioChannelInfo true;

if (_inUseChannels isEqualType []) then {
    {
        private _info = _x;

        if ((_info param [5, false]) isEqualTo true) then {
            private _channelNum = (_forEachIndex + 1) call BIS_fnc_radioChannelIDToChannelNum;

            if (_channelNum != -1) then {
                private _label = _info param [1, ""];
                if (_label == "") then {
                    _label = format ["Channel %1", _channelNum];
                };

                private _enabled = channelEnabled _channelNum;
                _channels pushBack [_channelNum, _label, (_enabled param [2, true])];
            };
        };
    } forEach _inUseChannels;
};

_channels
