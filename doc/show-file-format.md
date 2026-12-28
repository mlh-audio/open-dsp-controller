# Show file format (version 1)

A show file describes a whole installation: several amplifiers with their
complete state, groups across them, and show-level scenes. It is the unit
for offline preparation, for sending a prepared setup to the devices, and
for backups. Code: `app/lib/core/show/`.

- Encoding: UTF-8 JSON, pretty-printed by the app. Suggested extension
  `.dspshow`.
- Device states and FIR taps are stored **byte for byte** (base64), so a
  show file carries every field of a device, including fields the app does
  not interpret yet, and a backup restores exactly what was read.
- No vendor or product names are part of the format. The only device text in
  a file is the device name inside each state (as the device reports it).

## Show library in the app (U3a)

Every session is a show (UI design addendum, decision 3). The app keeps its
shows in a library in its support folder: `shows/<id>.dspshow` (this
format) and `shows/library.json` (app-side list: name, modified time,
counts, every IP the show opens, also of amps that never answered and
therefore have no amp entry yet, and the dismissed next-step hints). The
open show is saved every 30 s when something changed, when the app goes to
the background and when it quits; every write goes to a temporary file that
then replaces the old one. Amp states in a live show are snapshots of the
last read; the devices stay the authority.

Since U7 the menu saves the open show as a file (`Save show file …`) and
opens one (`Open show file …`, also on the start screen): it joins the
library as a new show and opens offline. `library.json` then also keeps,
per show, `offline` (prepared offline and not connected since: it opens
offline again) and `pendingSend` (amp ids whose prepared state waits for
`Send` or `Take`; their show state is not replaced by the device's).

## Versioning

| Key | Value |
|---|---|
| `format` | always `"open-dsp-show"` |
| `formatVersion` | integer, currently `1` |

A reader refuses files with a higher `formatVersion` than it knows (a newer
app wrote them) and migrates lower versions. Any change that an older reader
would misread raises the version. Unknown extra keys are ignored by version 1
readers and not written back.

## Top level

```json
{
  "format": "open-dsp-show",
  "formatVersion": 1,
  "name": "Hall A",
  "created": "2026-12-10T09:00:00.000Z",
  "modified": "2026-12-10T10:00:00.000Z",
  "amps": [ ... ],
  "groups": [ ... ],
  "scenes": [ ... ]
}
```

`created` / `modified` are optional ISO 8601 UTC times.

## Amp

```json
{
  "id": "a1",
  "label": "Left top",
  "location": "Rack 1",
  "mac": "02:00:00:00:00:01",
  "host": "10.0.9.11",
  "platform": "v118",
  "state": "<base64>",
  "firs": [ { "name": "Horn EQ", "taps": "<base64>" }, ... ]
}
```

| Key | Meaning |
|---|---|
| `id` | Stable id inside the file; groups and scenes refer to it. Unique. |
| `label`, `location` | User text. `location` is optional (rack, position). |
| `ratedVrms` | Optional number: the amp's rated output voltage (Vrms) from its data sheet, entered by the user for the limiter class check. App-side only, never sent. |
| `mac` | Device identity from the discovery reply (bytes 64-69), `AA:BB:CC:DD:EE:FF`, upper case, or `null` until the amp was bound once. Unique in a file; all-zero is not allowed. |
| `host` | Last known IPv4 address, or `null`. |
| `platform` | `"v118"` (state 2232 bytes) or `"v119"` (state 2687 bytes). Must match the platform digits of the device name in the state. |
| `state` | The device state image, base64. Same layout as the device's sync read and the preset file's state part. Expected gain class and platform come from the device name in its first 32 bytes. |
| `outputPresets` | Optional object: output channel (`"0"`–`"3"`) → `{ "preset": "<speaker preset id>", "locked": true }`. The preset must be in `speakerPresets`. App-side only. |
| `speakerLimits` | Optional object: output channel (`"0"`–`"3"`) → loudspeaker limit `{ "rmsVrms": 80, "peakVp": 112.8, "watts": 800, "ohms": 8, "rating": "continuous" }` (`watts`, `ohms`, `rating` optional; rating `continuous` / `program` / `peak`). Set by the limiter calculator or a speaker preset; the limiter page asks before a threshold goes above it. App-side only. |
| `firs` | `null` (the show does not manage FIR for this amp; sending leaves the device's FIR alone) or exactly 4 entries, one per output: `name` (up to 32 printable ASCII characters) and `taps` = 512 float32 little-endian (2048 bytes) base64. |

## Group

```json
{
  "id": "g1",
  "name": "Tops",
  "members": [ { "amp": "a1", "channel": 0, "io": "output" } ],
  "volumeOffsetDb": -3.0,
  "muted": false,
  "peq": {
    "bandCount": 2,
    "slots": [7, 8],
    "bands": [ { "slot": 8, "type": 0, "enabled": true, "gainDb": -2.0, "freqHz": 4000.0, "q": 2.0 } ],
    "excluded": [ { "amp": "a2", "channel": 0, "io": "output" } ],
    "conflicts": [ { "amp": "a1", "channel": 1, "io": "output", "slot": 8, "reason": "inUse" } ]
  }
}
```

Groups live only in the show file; the devices have no group concept. A
group's effects are always written into the member **states**, so the amp
states are the single source of truth and sending a show needs nothing but
the states.

| Key | Meaning |
|---|---|
| `members` | Channel (0-3) and side (`input` / `output`) of an amp. Members may span amps. |
| `volumeOffsetDb` | Relative group volume: how far every member was moved. Members keep their differences; a member at the end of its range is clamped (reported to the user when it happens). |
| `muted` | Last group mute applied to all members. |
| `peq.bandCount` | How many PEQ bands the group reserves (1-4, user choice, default 2). |
| `peq.slots` | The reserved PEQ slots (1-8; high-pass 0 and low-pass 9 are never group bands). |
| `peq.bands` | The group's values per reserved slot. `type` is the filter type code, `enabled` on/off, values as stored (float32). |
| `peq.excluded` | Members the user left out of the group EQ. |
| `peq.conflicts` | Member bands the group does **not** write: `inUse` (the band was switched on in the member when the group reserved it) or `otherGroup` (another group reserves it). The user resolves a conflict by choosing other slots, taking the band over (removes the conflict) or excluding the member. |

## Scene

```json
{
  "id": "s1",
  "name": "Soundcheck",
  "created": "2026-12-10T10:00:00.000Z",
  "slot": 0,
  "storedIn": ["a1"],
  "amps": [ { "amp": "a1", "platform": "v118", "state": "<base64>", "firs": null } ],
  "groups": [ ... ]
}
```

| Key | Meaning |
|---|---|
| `slot` | Optional. The device scene slot (wire number, from 0) the scene is stored in on every amp. Unique in a file. Missing until the scene got a slot. |
| `storedIn` | Optional. Ids of the amps whose slot holds this scene as it is now (stored after the scene was last stored or updated). Missing or empty: no amp. |

A show scene is a snapshot of every amp's state (and FIR) and of the groups.
Offline, recalling it changes the show only. With amps connected (U7) the
app recalls it through the device's own scene recall from `slot` for the
amps in `storedIn`, compares the read-back with the snapshot, and sends the
snapshot by verified import to the other amps (then stores their slot).
Storing or updating a scene stores the amps' current state in `slot`; the
device keeps a slot's data when the scene is deleted (it has no single-slot
delete). The slot name on the device is the scene name in printable ASCII,
at most 32 characters. A scene
may keep a snapshot of an amp that was removed from the show; recall skips
it, and amps added after the scene was stored stay as they are.

## Working with devices (engine behaviour)

- **Binding** (`ShowBinder`): an amp is matched by MAC first, by IP if it has
  no MAC. A device at the amp's IP with a different MAC is reported as
  another device. Platform and gain class must match; names with blocking
  issues are never bound. Each device is bound to one amp.
- **Diff** (`ShowSync.diffWithDevice`, `ShowDiff.compare`): every parameter of
  the parameter model, other differing fields by name, and FIR per output
  (read-back tolerance). Fields the platform does not take from an import
  are marked (`notTaken`).
- **Send** (`ShowSync.send`, `sendAll`): the adapter's verified import (FIR
  blocks too when the show manages them), limiter check, then a fresh read
  and diff. When the caller passes the device state the user saw the diff
  against and the device changed since, nothing is sent. Nothing is sent
  automatically.
- **Take from device** and **backup** (`ShowSync.takeFromDevice`, `capture`,
  `backup`) read the device's state (and FIR) into the show.

## Speaker preset

Optional top-level list `speakerPresets`: copies of the speaker presets the
show's outputs use (the app library lives in `speaker_presets.json`, same
entry format). Presets no output uses are dropped when the show is saved.

```json
{
  "id": "sp1",
  "name": "Top 12/1",
  "modified": "2026-12-11T08:00:00.000Z",
  "highPass": { "type": 4, "on": true, "gainDb": 0, "freqHz": 90, "q": 0.7 },
  "lowPass": { "type": 4, "on": false, "gainDb": 0, "freqHz": 20000, "q": 0.7 },
  "peq": [ ... 8 bands ... ],
  "fir": { "name": "Horn EQ", "taps": "<base64>" },
  "limiter": { "rmsThresholdVrms": 40, "rmsAttackMs": 20, "rmsRelease": 16, "rmsBypass": false,
               "peakThresholdVp": 80, "peakHoldMs": 10, "peakDecayMs": 200, "peakBypass": false }
}
```

| Key | Meaning |
|---|---|
| `id`, `name` | Unique id inside the file; name shown in the app (not empty). |
| `note`, `modified` | Optional user note and last change (ISO 8601 UTC). |
| `highPass`, `lowPass` | Filter slots 0 and 9 of the output (type code, on, gain dB, frequency Hz, Q). |
| `peq` | Optional: exactly 8 bands (slots 1–8). Missing: the preset leaves the PEQ alone (room tuning). |
| `fir` | Optional: FIR as in `firs`. Missing: the preset leaves the FIR alone. |
| `limiter` | RMS and peak limiter values; thresholds are volts at the amp output, so they need an amp of the right class. |
| `levelDb`, `delayMs`, `inverted` | Optional starting values for output level, delay and polarity. Sent when the preset is applied, free afterwards. Missing: left alone. |
| `speakerLimit` | Optional loudspeaker limit (same entry as in `speakerLimits`). Missing: the limiter thresholds are the limit. Applying the preset copies it to the output. |

## EQ file (`.dspeq`)

The 10 filter slots of one channel, saved and opened on the PEQ page. Not
part of a show file.

| Key | Meaning |
|---|---|
| `format`, `formatVersion` | `open-dsp-eq`, 1. Other versions are refused. |
| `name` | Where the EQ came from, for information only. |
| `bands` | Exactly 10 filter entries as in a speaker preset: high-pass, PEQ bands 1-8, low-pass. Values outside the stored limits are refused. |

## All shows (`.dspshows`)

Settings → Shows writes the whole library into one file and reads it back on
another computer.

| Field | Meaning |
|---|---|
| `format` | `open-dsp-shows` |
| `formatVersion` | `1` |
| `exported` | When it was written (UTC) |
| `shows` | List of complete show files as described above |

A show that cannot be read is skipped and counted; the others are imported. A
show with the same content is not imported twice, and a taken name gets a
number. Speaker presets of the library have their own file (`.dspspeakers`).

## Earlier versions

When the library saves a show, it keeps the content it replaces: at most one
version every 10 minutes, the last 20 of them, and before that one per day for
30 days. They are ordinary show files in `versions/<show id>/` next to the
library index, named after the time they were saved. Deleting a show deletes its
versions, too.
