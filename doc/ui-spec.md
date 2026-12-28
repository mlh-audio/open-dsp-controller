# UI specification

Status: draft for review, December 2026; revised after core milestones
M6–M10 and the live observation of another controller program against the
emulators (section 19 lists that revision). Describes the user interface of the
controller app for 4-channel DSP power amplifiers (Flutter: macOS, Windows,
iPadOS; mouse, keyboard and touch).

This document replaces an earlier external design draft. It keeps that draft's
structure and calm visual language and corrects it against the project's
protocol documentation and the core engine on `main`. Section 17 lists the
changes.

The design addendum `doc/ui-design-addendum.md` (December 2026) extends this
spec: shell with sidebar and inspector, fixed live page, show scenes via
device slots, speaker presets, undo, A/B and the design language. Where the
two differ, the addendum wins.

Evidence tags, as in the protocol docs: **[proven]** shown in emulation or
static analysis, **[derived]** plausible but not run end to end, **[open]**
needs a real amplifier. Every value range in this document is an app-side
placeholder until confirmed on hardware (`ChannelLimits`, `FilterLimits`).

Clean-room rule: the product shows no manufacturer or model names and no
logos. Reference apps were inspiration for interaction patterns only.
Mockups use neutral placeholders (`Amp 1`, `Class G39`, `192.0.2.11`).

---

## 1. Principles

1. **A value is set only when the device confirms it.** Every write is read
   back; the UI shows the read-back value, never the requested one.
2. **Calm when fine, clear when not.** Confirmed values carry no decoration.
   Colour and motion appear only for pending, deviating, unverified, stale or
   faulty state.
3. **Nothing invalid leaves the UI.** Controls are limited to the valid range
   of the parameter and platform. The core validates again before encoding.
4. **Honest about uncertainty.** Values the device cannot prove (peak limiter
   after preset load, estimated load impedance, temperature unit) say so.
5. **Dangerous actions are hard to do by accident** (section 9).
6. **Connecting is read-only.** Opening an amp, binding a show file, coming
   back from the background or reconnecting after offline only reads. The
   app never sends a value the user did not ask for in that moment.
7. **Both hardware platforms behind one UI.** Unavailable functions are hidden
   when they can never exist on that device and disabled with a reason when
   they exist but cannot be used now.

---

## 2. Information architecture

```text
Top bar: fleet sync summary | discovery & manual IPs | Live / Offline (show file) / Demo | Presets | Mute-all | UI lock | Settings
│
├── 1 Fleet overview (start screen)
│   ├── Amp cards with live telemetry and channel status
│   ├── Quick controls per channel: mute, volume; per amp: standby
│   └── Device settings (drawer): identity & class check, standby, rotary lock,
│       bridge, output mode + load per channel, scene name, device info
│
├── 2 Channel workspace (one amp, channel selector In 1-4 / Out 1-4)
│   ├── A Input & routing: source, priorities, gain matching, input level/mute/delay, names
│   ├── B Matrix 4x4 (panel; also reachable from A)
│   ├── C Filters & EQ: response graph, HP/LP, 8 PEQ, channel bypass, FIR (outputs)
│   └── D Dynamics & protection (outputs): RMS/peak limiter, noise gate,
│       advanced: dynamic EQ
│
├── 3 Groups: list, members, group volume/mute/PEQ, per-member result + retry
│
├── 4 Presets & files (drawer): device scenes, .sd import/export, show file,
│   show scenes
│
└── 5 Settings (section 14), About & licences, diagnostics / hardware check status
Bottom: event log (collapsed by default, opens automatically on errors)
```

Any parameter is at most two steps from the fleet overview: tap a channel row
(opens the channel workspace on that channel), then a tab.

---

## 3. Global elements

### 3.1 Top bar

- **Fleet sync summary**: `● 4/4 in sync`; turns into the worst device state
  when something is wrong (`▲ 1 deviating`, `✕ 1 error`, `○ 1 offline`).
  Click opens the event log filtered to the affected devices.
- **Discovery**: scan button, list of found amps, manual IP list (add, remove,
  per entry: last seen). Manual IPs are polled like discovered ones; loopback
  addresses (`127.0.0.x`) are allowed, so the emulator bridges can be used
  during development. The list refreshes every 4 s while it is open
  (`observedRescanInterval`) [observed vs emulator]. Per entry, from the
  discovery reply (`DiscoveryInfo`):
  - **MAC** (bytes 64–69) is the key of the list; the same MAC from another
    IP is the same amp (IP shown as changed). An all-zero MAC is listed with
    a `no MAC` hint and can only be bound by IP.
  - **Status** (byte 74, same codes as section 7.3) as a small badge. On the
    newer platform also the name given to the amp (bytes 32–63) and static
    IP or DHCP (byte 76, bit 4). Byte 75 is the vendor code of the name, not
    a network state.
  - **IP problem flag** (byte 76, bit 0): `⚠ Check IP configuration` with a one-line
    hint (link-local address, other subnet). The app still tries to open the
    amp. A newer-platform amp with a MAC that is not open in the show gets
    `Set up network …` right in the list (section 9.1), since it may not be
    reachable for opening.
  - An amp no longer heard stays in the list as `not seen since …`.
- **Empty state** (nothing found after 2 scans): checklist with same subnet,
  firewall / local network permission (section 13), cable, and `+ Manual IP`.
- **Mode**: `Live` (connected amps), `Offline` (editing a show file without
  hardware, section 8.3) or `Demo`. The addendum (decision 4) replaces the
  switch with a connection state of the show and moves Demo to the menu. Offline mode uses a distinct neutral frame
  colour and a permanent `OFFLINE – nothing is sent` label.
- **Demo mode**: simulated amps built into the app (the simulated amp of the
  test support code, both platforms) with a scenario picker that produces
  every state of section 7 (deviating, unverified peak, locked, stale,
  offline, each status code, open load, clip). Permanent `DEMO – no real
  amp` label and its own frame colour. For sales demos, screenshots and
  learning on an iPad without hardware. Nothing goes to the network. The
  firmware emulators are developer tools and are not shipped.
- **UI lock** (view only): disables every control except meters, navigation
  and unlock; unlocking needs a press-and-hold (optional 4-digit app PIN).
  For an iPad at FOH or a rack screen. App-side only; the amp's rotary lock
  is a separate device setting.
- **Mute all**: mutes every output of every online amp. Press and hold
  (2 s, with progress ring; addendum section 8); unmute restores the
  previous mute states and needs the same hold. Result listed per amp.
- Presets, settings (theme, language and the rest of section 14).

### 3.2 Event log

- Collapsible bottom panel; one line per event: time, device, channel,
  parameter, requested value, read-back value, result, attempts.
- Sequence numbers, packet counts and retries appear only here (and in an
  exportable diagnostic log), never in the main screens.
- Filters: device, severity, "only problems".
- Export as a diagnostic file (text, no amp names other than the user's own
  labels) for support.
- Opens by itself on errors, never for normal confirmations.
- Records changes that came from the device (rotary encoder, another
  controller) as `changed on device` entries (section 7.4).

---

## 4. Fleet overview (start screen)

```text
+------------------------------------------------------------------------------------------+
| ● 2/2 in sync   [Scan] [+ IP]   Live | Offline      [Presets] [Mute all] [Log ▴] [◐]     |
+------------------------------------------------------------------------------------------+
| ● Amp 1   Class G39 · 4 in / 4 out · Dante   192.0.2.11   Scene "Main"   PSU 41°         |
|           [Standby] [Rotary locked 🔒] [⚙]                                               |
|  CH  Name           Signal        GR     Vpk    A     Ω est   Temp  Status      Vol  M   |
|  1   Sub L          ▕█████▒  ▏    -2.0   64.2   14.1  4.5     48°   Active     -3.0  ·   |
|  2   Sub R          ▕█████▒  ▏    -2.0   63.8   13.9  4.6     47°   Active     -3.0  ·   |
|  3   Top L          ▕███     ▏     0.0   28.4    3.5  8.1     43°   Active      0.0  ·   |
|  4   Spare          ▕        ▏     0.0    0.0    0.0  —       39°   ⓘ Open load  -∞   M   |
+------------------------------------------------------------------------------------------+
| ○ Amp 2   Class G42 · 4 in / 4 out   192.0.2.12   offline since 21:04   [Remove] [Retry] |
+------------------------------------------------------------------------------------------+
```

- Layout adapts: rows (desktop, wide), cards in a grid (iPad portrait).
  Racks/locations are user-defined headings (app-side, stored in the show
  file).
- **Header per amp**: device sync dot, user label (app-side, defaults to
  `Amp n`), gain class and I/O from the device name, interface (Dante shown
  only when the name says so, section 10), IP, scene name, PSU temperature,
  standby, rotary-lock indicator, settings.
- **Per channel** (from the heartbeat, section 7.3):
  - **Signal**: one level meter per channel. The device reports one DSP level
    per channel; where it is tapped is [open] (the vendor software labels it
    "input"). Scale: 0 dB = the device's indicator threshold; do not label it
    dBFS. Clip/over indicator from the over-threshold flag (older platform)
    or the input clip flag (newer platform, flag 0 = clip, `inputClip`) and
    state 5. No separate input and output meters.
  - **Output level (optional column)**: Vpk relative to the maximum voltage
    of the gain class, in dB (`−9.9 dB of 93.9 V`), as headroom. The other
    controller program shows its output meter this way [observed vs
    emulator]. Off by default.
  - **GR**: limiter gain reduction in dB (0 = none). One value; there are no
    separate RMS/peak indicators [proven, v118]. A negative device value is
    active reduction on both platforms, a positive one counts as none
    (`limiterReductionDb`) [observed vs emulator on the newer platform].
  - **Vpk, A**: output peak voltage and current of the last measurement
    window. Idle channels read 0 [proven].
  - **Ω est**: V/A when the current is above 0.1 A, labelled as an estimate;
    `—` otherwise.
  - **Temp**: per channel plus PSU, whole numbers, unit shown as `°` until
    confirmed [open].
  - **Status**: badge from the state code (section 7.3).
- **Quick controls**: mute per output, volume per output (drag or click to
  type), standby per amp (confirm, section 9). Each shows its own sync state.
- Tap/click a channel row → channel workspace on that output.
- Offline amps stay listed, dimmed, with "offline since" and actions; values
  are not shown as live (section 7.2).
- **Connecting**: from `Open` until the first reply the card shows
  `connecting…` with the values hidden (not zero). The first heartbeat can
  take several seconds after the state read [observed vs emulator].

---

## 5. Channel workspace

Header (always visible): `← Overview`, amp label, channel selector
`In 1 2 3 4 | Out 1 2 3 4` (names shown), matrix button, copy/paste of
channel settings (app-side, with a preview of what will change).

Quick strip per selected channel: name, volume, mute, delay (ms, with metres
at 343 m/s as secondary text), polarity (outputs only, see below).

### 5.1 Input & routing (inputs)

Data per input channel, from the device state image (offsets relative to the
channel block unless noted):

- **Source**: Analog / Dante / AES (only sources the device offers).
- **Priority chain** per input: first, second and backup source, plus **one
  switch-over threshold for the chain** (signed byte, dB assumed [open]),
  shown as a small flow `Dante → AES → Analog · switch below −40 dB`.
- **Gain matching per source**: level (dB) and delay (ms) for analog, Dante
  and AES, shown as a 3-row table (not per priority step).
- **Input level** (dB), **input mute**, **input delay** (ms).
- **Source name** (16 characters, ASCII; counter shows remaining characters).
- Fields whose meaning is still open (analog matrix byte, the per-channel
  gain floats in the image tail) are **not shown** until confirmed.

### 5.2 Matrix 4×4

- Panel with inputs as columns and outputs as rows; each cell: level (dB)
  and mute. Desktop: click to select, type or drag; touch: tap to open a
  fine-adjust popover (no tiny corner tap targets).
- Muted cells are visibly different by text (`M`) and fill, not by colour
  alone. Each cell shows its own sync state.

### 5.3 Filters & EQ (inputs and outputs, 10 slots each)

```text
+------------------------------------------------------------------------------------+
| Response graph (log 20 Hz–20 kHz, −24…+18 dB)                     [Channel bypass] |
|   ── total   ── PEQ (own)   ── PEQ (group-reserved)   ┄┄ HP/LP   ··· FIR (outputs)    |
+------------------------------------------------------------------------------------+
| HP (slot 1)  [on] BW 24 · 38.0 Hz     | PEQ 2–9  [2][3][4][5][6][7][8][9]           |
| LP (slot 10) [off] LR 24 · 125 Hz     | Type Peaking ▾  on/off  F 62 Hz  G +4.5  Q 4.2|
+------------------------------------------------------------------------------------+
```

- **Slot numbering in the UI**: slot 1 = high-pass, slots 2–9 = PEQ bands
  (labelled `PEQ 1–8`), slot 10 = low-pass. Internally 0, 1–8, 9 [proven].
- **High-/low-pass types** (from the documented type list, nothing else):
  Butterworth 12 / 18 / 24 / 36 / 48, Bessel 12 / 24 / 48, Linkwitz-Riley
  12 / 24 / 48 dB/oct. The picker is grouped by family and only offers these
  combinations.
- **PEQ types**: peaking, low shelf, high shelf, allpass 1st order, allpass
  2nd order, generic low, generic high, Butterworth low, Butterworth high,
  Bessel low, Bessel high. Gain/Q fields are disabled for types that do not
  use them (exact per-type parameter use [open]; until confirmed all fields
  stay editable).
- Each band on/off (disabled bands keep their values), channel bypass per
  filter block.
- **Graph interaction**: drag a handle = frequency + gain; scroll wheel or
  pinch = Q; double-click/tap a handle = numeric editor; `Shift` = fine.
  While dragging, the graph follows the finger instantly; the app sends the
  value rate-limited and the final value on release, then verifies it. The
  handle shows "pending" only if confirmation takes longer than 300 ms.
- The response curve is computed in the app from the band parameters
  (approximation of the device's biquads, labelled as computed).
- **Group-reserved bands** (section 6) are drawn in the group colour with the
  group name; editing them here asks whether to edit for the whole group or
  detach the band from the group for this channel.

### 5.4 FIR (outputs only)

- 512 taps per output channel, stored in the amp, **independent of device
  scenes**: recalling a scene does not change the FIR [proven for v118
  storage, derived for recall].
- Panel: FIR name (up to 32 characters, from the device), state
  `active / bypassed`, `Load file…`, `Remove` (resets to pass-through),
  `Read back`.
- **Bypass switch** maps to the device byte 1 = bypassed, 0 = active
  [proven via the vendor software and the newer-platform emulator]. Factory
  state is bypassed, so a freshly loaded FIR has no effect until the user
  activates it; the panel says so after loading.
- File loading: plain text or CSV with one coefficient per line (comma or
  newline), max 512 values; the FIR name defaults to the file name (cut to
  32 characters, editable); shorter files are zero-padded (shown), longer files are
  refused. NaN, infinite values or |x| ≥ 128 are refused. Sample rate is not
  in the protocol; the UI assumes 48 kHz for the plotted response and the
  length in ms and says "assumed" [derived].
- Loading is a confirmed action (section 9): the channel is muted during
  the transfer by default (opt-out), a progress bar shows the transfer, then a
  read-back compares the taps with tolerance 1e-6 and reports
  `loaded / differs (re-send)`. The device stores taps quantised (up to
  3·10⁻⁸ off, observed), so the comparison is never bit-exact.
- Preset files can carry FIR blocks (section 8.2); the import dialog lets the
  user choose whether to apply them.

### 5.5 Dynamics & protection (outputs)

**RMS limiter**: threshold in **Vrms**, attack (ms), release, auto, bypass.
**Peak limiter**: threshold in **Vp**, hold (ms), decay (ms), bypass.

- Value ranges the newer platform enforces [proven-emu]: RMS attack
  1–65535 ms, RMS release 2–32, peak hold up to 2000 ms (larger values are
  clamped), peak decay 20–4000, thresholds 0 … max + 1 V. Writes outside
  these ranges are acknowledged but ignored, so the controls must clamp to
  them; the older platform uses the same placeholders until confirmed.
- Thresholds are limited to the device's maximum for its class (the device
  reports it; the slider ends there and shows `max 93.9 V`).
- **Expected real voltage**: shown under each threshold when the class in the
  device name differs from the class the user expects for this amp
  (section 4, device settings). Example: `Set 80 V · this amp is class G42
  but reports G39 → expect ≈ 106 V`. The warning is about **device name
  vs. expected class**, not about the load.
- Hint, not alarm: "The peak limiter may let through up to about 2 dB more
  than set [derived]. Use the RMS limiter as the main protection and verify
  peak settings with a meter."
- **Live gain reduction** meter next to the limiter blocks (same value as on
  the overview). No separate RMS/peak LEDs.
- **Peak limiter after preset recall/import/power-up**: active peak limiters
  are shown as **unverified** (section 7.1) with a per-channel
  `Write again` button (`refreshPeakThreshold`). The badge stays until the
  user writes again or dismisses it after measuring.
- **Noise gate**: on/off on both platforms. On the newer platform also a
  **threshold in dB** (signed, default −70 dB) [proven via vendor software];
  on the older platform the threshold is fixed and not shown.
- **Advanced → dynamic EQ** (collapsed by default): one block per output with
  **3 crossover frequencies that split it into 4 bands**; per band attack,
  hold, release, knee and a 4-point characteristic; one bypass. The meaning
  of the 4 points is [derived], so the editor shows them as numbered points
  with their raw values until confirmed. Hidden entirely until the field
  meanings are confirmed on hardware, unless the user enables "show
  unconfirmed functions" in settings.
- Polarity is an **output** setting only (the device state has no input
  polarity) [proven].

---

## 6. Groups

- A group has members = (amp, channel, input or output). Members may span
  amps. Group definitions live in the app/show file, not in the amp.
- Group controls: **volume** (relative: moves every member by the same dB
  offset and keeps their differences; members that hit their range limit are
  flagged `clamped`), **mute**, **PEQ**.
- **Group PEQ reserves PEQ bands**: the device has no separate group EQ
  layer, so a group reserves fixed PEQ bands in every member. The user sets
  per group how many bands it reserves (1–4, default 2); the app proposes the
  highest bands that are free on all members. The group writes the same
  values into exactly those bands of every member.
- **Conflicts are never overwritten**: if a reserved band is already in use
  on a member (enabled, or reserved by another group), the app writes nothing
  to that band, marks the member `band conflict` and lets the user choose:
  pick other bands, take over the band for the group (confirmed, shows the
  old values), or leave the member out of the group EQ. All other bands and **HP/LP are never written by a group**
  [core: `applyGroupEq`]. The info line says so: "HP/LP and the other bands
  stay per channel."
- Group level and mute are written as ordinary channel writes (volume,
  mute) to every member, one verified transaction per amp, all amps in
  parallel. The vendor's function list names a "group volume" command
  (93); its payload is not documented, so the app does not use it. A
  group change over several amps is one undo step.
- **Per-member result** list: `confirmed`, `sending`, `deviating (set −2.5,
  device −4.0)`, `offline`, with `Retry` per member and `Retry all failed`.
  No sequence numbers here (they go to the log).
- On-device **channel links** (link mask stored in the device state) are a
  separate, device-side feature: shown read-only as a link icon between
  channels in the channel selector, with the note that writes from this app
  address channels individually [open: whether firmware applies stored links
  to later single writes].

```text
+-------------------+-----------------------------------------------------------+
| Groups            | Group "Subs" · 4 members on 2 amps                        |
| ● Subs            | Volume offset [ −2.5 dB ]  [Mute]   PEQ 2 bands: 7–8 [edit]  |
| ▲ Delays (1)      | HP/LP and the other bands stay per channel.               |
| ● Fills           |-----------------------------------------------------------|
|                   | Amp 1 · Out 1 Sub L      ✓ confirmed                      |
|                   | Amp 1 · Out 2 Sub R      ✓ confirmed                      |
|                   | Amp 2 · Out 1 Sub C      ◌ sending                        |
|                   | Amp 2 · Out 2 Sub Rear   ▲ deviating  set −2.5 / dev −4.0 [Retry] |
+-------------------+-----------------------------------------------------------+
```

---

## 7. Sync and state model

### 7.1 Parameter states

| State | Meaning | Visual |
|---|---|---|
| Confirmed | read-back equals the value shown | no decoration |
| Sending | write queued or in flight, not yet read back | after 300 ms: thin animated outline in the accent colour + spinner glyph |
| Deviating | read-back differs (clamped, rejected) | orange outline, `▲`, tooltip/long-press `set X · device Y`, `Retry` / `Accept device value` |
| No answer | no ACK and no read-back after all attempts (ACK wait doubles 150 ms → 1050 ms) | orange outline, `▲`, `no answer from amp`, `Retry`; the shown value goes back to the last read-back. Never dropped silently. |
| Unverified | device cannot prove the live value (peak limiter after preset load/import/power-up) | violet dashed outline, `?`, `Write again` |
| Changed on device | value changed outside this app (rotary encoder, another controller) | brief highlight, then confirmed; log entry |
| Locked | device busy with an import (own or another controller's) | lock glyph, control disabled |
| Stale / offline | no fresh data | value greyed, last value kept with age (`12 s ago`) |

Values whose meaning or range is not confirmed on hardware (`Evidence`
`derived`, `TelemetryFieldInfo` not confirmed) carry a small `ⓘ unconfirmed`
glyph next to the label, not on the value. Long-press or hover shows the
source: `emulator`, `documented` or `derived`. Diagnostics has a page
`Hardware check status` that lists every placeholder (ranges, timings,
units) from the core, so the uncertainty is visible without cluttering the
main screens.

Out-of-range input never reaches a state: the control stops at its limits;
typed values outside the range are refused inline with the valid range.

### 7.2 Device states

| State | Rule | Visual |
|---|---|---|
| Connecting | opened, no reply yet | spinner, values hidden, `connecting…` |
| In sync | all known parameters confirmed, heartbeat fresh | small green dot + `✓` (no banner) |
| Sending | at least one job in flight | dot pulses in accent colour |
| Deviating | at least one parameter deviating or unverified | orange `▲` / violet `?` with count |
| Error | communication error or a channel in fault/DC/short/power error | red `✕`, card border red |
| Locked | import running (own: progress; other controller: notice) | lock overlay on the card, controls disabled |
| Telemetry stale | no heartbeat reply for > 1 s (placeholder) while the amp still answers or within the grace period | meters hatched and greyed, `stale` label; controls stay usable |
| Offline | nothing received for > 3.5 s (`MonitorConfig.offlineAfter`; the point where another controller program reports a failed connection, observed vs emulator) | card dimmed, `offline since …`, controls disabled |

Telemetry and control are separate: a stale heartbeat must never leave frozen
meters looking live. Coming back online (or back from the background on
iPadOS) re-reads the full state and shows differences as `changed on
device`; nothing is re-sent (principle 6).

### 7.3 Channel status codes (heartbeat)

One table, mapped per platform by the adapter. Severity drives the colour.

| Code | Older platform (firmware evaluation) | Newer platform (vendor names) | UI text | Severity |
|---|---|---|---|---|
| 0 | output > 30 V, nothing else | Normal | Active | none |
| 1 | standby | Standby | Standby | neutral |
| 2 | amp module fault line | Fault | Protect / fault | error |
| 3 | open load (counted in polls) | Warning (another controller program lights its `Open` indicator) | Open load (hint) | info |
| 4 | current > 10 A and V/A < 1 Ω | Overload (that program: `Load` indicator) | Short / overload | error |
| 5 | clip line or clip latch | Clip | Clip | warning |
| 6 | DC protect line | DC protection | DC protect | error |
| 7 | — | Power error | Power error | error |
| 8 | output ≤ 30 V | None | Idle | none |
| 9 | — | Temperature | Over temperature | error |
| 10 | — | Limit (that program: meter colour only) | Limiting | info |
| 11 | — | Sleep | Sleep | neutral |

- Open load is a hint, never an alarm: detection depends on the poll rate.
- Short (code 4) is only detected above 10 A [proven, older platform].
- The older platform does not transmit an over-temperature line; the UI shows
  temperatures only and adds no own alarm until the unit is confirmed.
- Unknown codes show `Status n` (neutral) and a log entry.
- Newer-platform mapping of 3, 4 and 10 is observed as another controller
  program's display against the emulator with injected values, not on
  hardware.

### 7.4 Changes from outside the app

- The amp has a front-panel encoder, and other controllers may be connected.
- Both platforms: the app re-reads the device state when a channel
  workspace opens and periodically while idle (interval placeholder: 10 s),
  and reports differences as `changed on device`.
- Newer platform, in addition: the firmware has change notices to other
  registered controllers and an "import in progress" notice [static only].
  They were **not** emitted in the emulator with two controllers [observed].
  If they arrive, the app updates from them and shows `Locked by another
  controller` during a foreign import; the UI never depends on them.
- Frames another controller program sends with channel `0xFE` (not a valid
  channel) are ignored.
- The app never silently overwrites a device-side change. In offline/show-file
  context differences are shown as a diff (section 8.3).

---

## 8. Presets, files and offline editing

### 8.1 Device scenes

- Slot list read from the device: 24 slots on the older platform
  [proven-emu], 40 on the newer one [derived from the reply size]. Each
  slot: number, name, `Recall`, `Save here`.
- **Empty slots** (no name, or erased) are visible and **cannot be recalled**.
  The device has no single-slot delete: its delete operation clears the
  names of **all** slots and keeps their data [proven-emu]. The app offers
  it only as `Clear all scene names` (confirmed action, list of the names
  that will go); the app treats a nameless slot as empty.
- Recall: confirm when outputs are not muted; after recall the adapter reads
  back limiters and marks active peak limiters unverified (section 5.5). If
  recall of an erased slot is detected, the previous state is restored and
  shown as an error, never as success.
- Save: "Saving… do not switch the amp off" until confirmed (a power loss
  while saving leaves a mixed scene [proven]).
- Scene name field (32 characters) in device settings. After a file import
  the newer platform sets its own scene name text (`PC Recall` in the
  emulator); the app shows what the device reports.
- Slot count: as reported by the directory read (24 older platform
  [proven-emu], 40 newer platform [derived]).

### 8.2 Preset files (.sd)

- **Export**: device state plus, if chosen, the 4 FIR blocks and trailer
  (the form the vendor software writes); file name suggestion from amp label
  and scene.
- **Import**: shows what the file contains (platform, class from the name,
  scene name, FIR yes/no) before anything is sent; class mismatch asks the
  user. Older-platform files on a newer amp: by default the firmware
  converts them like the vendor software does (noise-gate thresholds −70 dB
  added; in the emulator the firmware also changed input volumes 0 → −18 dB
  and set the gain fields to the class); a setting allows `take values
  literally` (`V118Conversion`). The dialog says which applies, and the
  result lists the values the conversion changed.
- During import the device is **locked**: overlay on the card and in the
  channel workspace, progress, no controls. Afterwards: full read-back,
  limiter check, result `imported / differs in n fields (show) / failed`.
- Newer platform: the firmware does not take every field from a file
  [proven-emu]. Scene name becomes the device's own text, priorities, gain
  fields, rotary lock and limiter maximum values are not applied; noise-gate
  thresholds are. The result screen lists the fields not applied by the
  device (not as errors). The app cannot write them afterwards: single
  commands for priorities and rotary lock exist on the newer platform, but
  their payloads are unknown [open]. The result says `set on the amp or
  later version`.

### 8.3 Show file and offline editing

- A **show file** (app format, JSON) holds: amp list (label, expected class,
  location, IP or binding), each amp's full state image (and FIR), groups,
  rack headings. It is the unit for offline work.
- Offline mode edits the show file only; the editors are the same screens
  with the `OFFLINE` frame. Validation uses the platform limits of the stored
  amp.
- Going live: each show-file amp is **bound** to a discovered amp (by MAC
  from the discovery reply, by IP for amps without a MAC yet, or chosen by
  the user; class and platform must match). For every bound amp the
  app shows a diff (`show file vs device`) and offers `Send to device`
  (confirmed, uses the verified import) or `Take from device`. Nothing is sent
  automatically. If the device changed between the diff and `Send`, the app
  sends nothing and shows the diff again. Format: `doc/show-file-format.md`.
- **Binding status per amp** (`ShowBinder`): `bound by MAC`, `bound by IP`,
  `not found`, `platform differs`, `class differs`, `blocked` (name refused),
  `already bound`. Only bound amps can be sent to.
- **Send to several amps**: one confirmation lists every amp and its number
  of differences; sends in parallel; one result row per amp with `Retry`.
- **Take from device** overwrites that amp in the show file: confirmed, the
  previous show-file state is kept as an undo step.
- **Show scenes** (`ShowScene`): snapshots of several amps at show level,
  stored in the show file. `Store`, `Update`, `Recall`; recall live is a
  confirmed action that lists the amps and differences and sends through
  the verified import (section 9); recall offline only changes the file.
- **Autosave and recovery**: the open show file is saved to a recovery copy
  every 30 s and on every send; after a crash the app offers to restore it.
  Recent files list on the start screen.

---

## 9. Dangerous actions

| Action | Protection |
|---|---|
| Output mode Low-Z / 70 V / 100 V (per channel) | Dialog names amp and channel, the new mode and its effects: limiter thresholds checked against the new mode; on the newer platform 70 V also sets the output high-pass to 100 Hz [proven-emu], shown in the dialog. Type-to-confirm (`70V`) for 70/100 V. Older platform: done through a full verified import (workaround) and shown as such. |
| Load (Ω) per channel | numeric field with range; change logged |
| Standby (amp) | confirm when any output carries signal; result shown |
| Bridge (pair 1+2, 3+4) | confirm with wiring warning; bridged pair shown as one channel [open: which settings apply] |
| Mute all / unmute all | press-and-hold or confirm |
| Scene recall / file import | confirm; device locked; limiter check after |
| Show scene recall (live) / send show to several amps | confirm with the list of amps and their number of differences; verified import per amp; result per amp |
| Take from device (show file) | confirm; previous show-file state kept as undo step |
| Clear all scene names | confirm with the list of names that will go; the device has no single-slot delete [proven-emu] |
| FIR load / remove | confirm; channel muted during transfer by default; read-back |
| Peak limiter "write again" | per channel, no confirm needed (re-writes the stored value) |
| Rotary lock | simple toggle, state shown on the card |
| Factory reset | **not in the app** (the command exists in the core, unused). |
| Firmware update | **not in the app.** The update command is never sent. |
| Network setup (DHCP / static IP, newer platform) | `Device` page section `Network`, or `Set up network …` in the discovery list for an amp with the IP problem flag. Two steps: form with checks, then a confirmation with now / new and the effects; then the flow of section 9.1. Never the single IP command (function 78: forces a /24 mask and a .1 gateway). |
| Identify amp | `Device` page, newer platform only: set form (status 0) with read-back; the app turns it off after 30 s [proven-emu; what the amp shows is open] |
| UI lock / unlock | press-and-hold to unlock (optional PIN); app-side only |

### 9.1 Network setup (U8)

The newer platform takes a network setup (function 4, status 1, 23 bytes:
MAC, mode 1 = DHCP / 2 = static, IP, mask, gateway, 4 zero bytes). Like the
vendor software the app sends it **as a broadcast**; only the amp with that
MAC takes it [proven-emu]. A broadcast reaches the amp whatever address it
has, which is also the app's way back.

1. **Read**: opening the `Device` page reads the current setup (function 4,
   read only). Changing it needs that read: it is the setup to go back to.
   From the discovery list the current setup is usually not readable; the
   confirmation then says that there is no automatic way back.
2. **Form**: DHCP or static. Static checks: four numbers 0–255, contiguous
   mask /1–/30, not the network or broadcast address, not 0.x / 127.x /
   multicast, gateway inside the subnet and not the amp itself (0.0.0.0 =
   none), and not an address another amp (other MAC) answers at. Warning
   only: this computer has no address in the new subnet. The current setup
   cannot be sent as "new".
3. **Confirm**: now → new, the connection drops for a moment, other control
   software must find the amp at the new address, the way back (or that
   there is none), and that apply timing and persistence are not confirmed.
4. **Run**: send twice, then discovery (broadcast, the new static IP and the
   old address) until the amp's MAC answers at the new address (static) or
   anywhere (DHCP). Timeout 15 s [placeholder]. Found: the amp moves to the
   new address in the show (label kept, read again read-only) and the setup
   is read back (`Network changed`, or `not read back` when the read fails
   or differs). Not found and the previous setup known: that setup is sent
   back the same way and the amp looked for at its old address (`Previous
   setup sent back`). Otherwise `Amp not found` with `Search again`
   (discovery only, nothing sent): an amp that only applies a setup after a
   restart shows up there. The dialog cannot be closed while it runs.
5. Each outcome goes to the event log.

Open on hardware: when the amp applies a setup (the emulator applies IP,
mask and gateway only in the main loop it does not run), whether it keeps
it after a restart, and what it does without a DHCP server.

---

## 10. Platform availability

The adapter exposes capabilities; the UI never checks platform numbers itself.

| Function | Older platform (005) | Newer platform (106) |
|---|---|---|
| Sources | Analog, AES [derived from firmware strings]; Dante block exists in the image but no Dante hardware | Analog plus the plug-in card the name reports (Dante: interface digit 2; AES card) |
| Noise gate | on/off | on/off + threshold dB (−100…0, emulator) |
| Input clip flag in the heartbeat | over-threshold flag | input clip (flag 0) |
| Change notices from other controllers | no (periodic re-read) | static only, not seen in the emulator; periodic re-read as well |
| Output mode change | via full import (workaround) | single command, verified; 70 V side effect on HP |
| Peak limiter after load | unverified + write again | same (timing risk not excluded) |
| FIR 512 taps | yes | yes |
| Preset file form | 2232 B state (+ optional FIR) | 2687 B state (+ FIR) |

Not available: hidden. Available but not usable now (offline, locked,
standby): disabled with a one-line reason on hover/long-press.

Device identity: gain class and I/O come from the device name. The model
cannot be read from the device; the user sets the **expected class** per amp
once (device settings), which enables the class check.

---

## 11. Visual system

### 11.1 Colour tokens

The values below are the first draft. Current values (design v4) are in
`app/lib/ui/theme/tokens.dart`; the meanings and contrast rules here still apply.

Dark is the default (stage/FOH). All text colours reach at least 4.5:1 and
all state colours at least 3:1 on `bgSurface` in both modes. Each hue has one
meaning.

| Token | Role | Dark | Light |
|---|---|---|---|
| `bgCanvas` | background | `#0F1217` | `#F3F5F8` |
| `bgSurface` | cards, panels | `#171C24` | `#FFFFFF` |
| `bgElevated` | tabs, dialogs, hover | `#202733` | `#E6ECF2` |
| `borderHairline` | dividers, confirmed controls | `#2B3444` | `#CBD5E1` |
| `borderStrong` | focus ring, input outlines | `#5B6B82` | `#64748B` |
| `textPrimary` | values, names | `#E6EDF5` | `#111827` |
| `textSecondary` | labels, units | `#93A1B5` | `#4B5563` |
| `accent` | selection, own PEQ, sending | `#2DD4BF` | `#0F766E` |
| `group` | group-reserved bands and controls | `#60A5FA` | `#1D4ED8` |
| `crossover` | HP/LP curves (structural, neutral) | `#CBD5E1` | `#475569` |
| `ok` | device in sync dot only | `#22C55E` | `#15803D` |
| `deviating` | deviating, warning, clip | `#FB923C` | `#C2410C` |
| `error` | error, fault, short, DC | `#F87171` | `#B91C1C` |
| `unverified` | unverified only | `#A78BFA` | `#6D28D9` |
| `hint` | open load, info | `#22D3EE` | `#0E7490` |
| `offline` | stale/offline values | `textSecondary` at 60 % + hatch | same |

Meters: neutral fill up to the indicator threshold, `deviating` above, `error`
on clip. Gain reduction bars in `deviating` (hanging from the top).

### 11.2 Shape and text before colour

Every state has a glyph and a word besides its colour: `✓` confirmed (device
level only), `◌` sending, `▲` deviating, `?` unverified, `✕` error, `ⓘ` hint,
`🔒` locked, hatch for stale. Line styles in the graph: solid (PEQ), dashed
(HP/LP), dotted (FIR), thick (total).

### 11.3 Typography

Current sizes: `app/lib/ui/theme/tokens.dart` and `app_theme.dart`.

- UI: Inter (bundled, OFL), fallback system font.
- Numbers: Inter with tabular figures, so live values do not jitter
  (tokens v2, addendum section 9; JetBrains Mono was removed in U3a).
  Large values and titles from 20 pt: Inter Display (bundled, OFL).
- Scale: screen title 18, card header 15, value 13 mono, label 12, section
  label 11 semibold uppercase (+0.5 letter spacing; the only text under 12).
- iPad: same scale × 1.1 via text scaling; respects the system text size.

### 11.4 Motion

Only for state changes (sending pulse, deviating flash once). Meters update at
the poll rate without easing tricks. "Reduce motion" turns pulses into static
glyphs.

---

## 12. Interaction and accessibility

- **Desktop**: drag, scroll wheel, `Shift` = fine steps, double-click =
  numeric entry, `Alt`/`Option`-click = default value, right-click = context
  menu (copy, paste, reset, show in log). Shortcuts with `Cmd` on macOS and
  `Ctrl` on Windows: channel switch `1–4` / `Shift+1–4`, mute `M`, undo
  `Cmd/Ctrl+Z` for the last own change (app-side, re-sent and verified).
- **Touch**: targets at least 44×44 pt, 48 pt for faders and live controls;
  long-press replaces hover; pinch for Q; a numeric pad popover instead of the
  system keyboard for numbers.
- **Keyboard and screen reader**: every control focusable with a visible
  focus ring (`borderStrong`); semantics label = name + value + unit + state
  (`Output 1 volume, minus 3 dB, confirmed`); meters are not announced live.
- **Text size**: layouts work up to 200 % text scaling without cut-off values
  (values wrap below their label, tables scroll horizontally).
- **Contrast**: respects "increase contrast" / high contrast (hairlines and
  state outlines become `borderStrong`, hatch patterns denser).
- **Keyboard only**: every screen and dialog is usable without a mouse;
  tab order follows the visual order; `Esc` closes dialogs and never confirms.
- **Responsive**: overview rows → cards; channel workspace tabs become a
  bottom bar on narrow widths; split view and Stage Manager supported.

---

## 13. Platform specifics

- macOS: menu bar with standard shortcuts (About, Settings `Cmd+,`); local
  network permission text; window title bar inset.
- Windows: high DPI (125–200 %); network interface selection when several are
  up (wired + Wi-Fi), used for discovery broadcast (multi-interface behaviour
  is [open]); first-run hint for the firewall prompt.
- iPadOS: safe areas, local network permission, keep screen awake while the
  overview is visible (setting). Going to the background stops polling;
  coming back marks everything stale, re-reads every amp and sends nothing.
- Denied local network permission (macOS, iPadOS): a full-width notice with
  a button to the system settings instead of an empty amp list.

---

## 14. Settings, About and localisation

### 14.1 Settings

App-side, stored per user (not in the show file unless noted) as
`settings.json` in the app's support folder (since U3a):

- Language: system, English, German.
- Theme: dark (default), light, follow system.
- Show next-step hints (addendum section 3), on by default.
- Show unconfirmed functions (dynamic EQ editor etc.), off by default.
- FIR load: mute channel during transfer (default on).
- Newer platform: older-platform file conversion `firmware converts`
  (default) / `take values literally` (section 8.2).
- Diagnostics: copy the event log; About and licences.
- Manual IPs belong to the open show since U3a (addendum decision 3); the
  settings only point there.

Not built yet, and therefore not shown in the settings (cleanup 1,
December 2026): network interface choice for discovery (Windows/macOS),
overview output-level column (section 4), keep screen awake (iPadOS), UI
lock PIN, `Hardware check status` (section 7.1).

### 14.2 About and licences

- App name, version and build, `© Marvin Luca Hannas. All rights reserved.`
  (holder as in `LICENSE`), no manufacturer names or logos.
- `Licences` opens Flutter's `showLicensePage()` (required by `NOTICE`); the
  bundled fonts' OFL texts are registered with `LicenseRegistry` so they
  appear there too.
- Reachable from settings, the macOS app menu and the Windows/iPad overflow
  menu.

### 14.3 Localisation

- English is the base language, German the second; every user-visible string
  lives in ARB files (`flutter gen-l10n`) from U1 on, including dialogs,
  status labels and event log texts. Code, logs exported for support and file
  formats stay English.
- Numbers follow the locale for display (`−3,5 dB` in German). Numeric entry
  accepts both `,` and `.` as decimal separator. Units and symbols (dB, Hz,
  ms, V, Ω) are not translated.
- Strings sized for German (about 30 % longer): no fixed-width labels; golden
  tests run in both languages.

---

## 15. Testability

**Rule: the whole UI is testable automatically with Flutter's own test
tools.** A screen, dialog or control without tests is not done. Every UI
milestone (U1–U7) ships its widget, flow and golden tests in the same PR.

- Widgets get state from injectable controllers; no network or timers in
  widgets. Clocks are injectable so `pump` is deterministic.
- A fake device layer (built on the simulated amp in `app/lib/demo/`) can
  produce every state in section 7: deviating, unverified peak, locked
  (own and foreign import), stale telemetry, offline, every status code,
  change notices.
- **Every interactive control and every state badge has a stable `Key`**
  (naming scheme `<area>_<what>_<amp>_<channel>`, for example
  `sync_<amp>_<param>`, `btn_rewrite_peak_<amp>_<ch>`,
  `matrix_<amp>_<in>_<out>`) and a semantics label (section 12). Tests find
  controls by key or semantics, never by text, so they work in English and
  German.
- No real network, file dialog or platform channel inside widgets: discovery,
  transport, file picker, clock and settings storage are injected, so every
  screen runs in `flutter test` without hardware.
- The same fake device layer backs the demo mode (section 3.1), so every
  demo scenario is also a test fixture.
- Suites: `app/test/ui/widgets/` (ranges, empty slots, lock overlay, unverified
  peak), `app/test/ui/flows/` (output mode dialog, group PEQ never touching HP/LP,
  member retry, show file bind + diff), `app/test/ui/golden/` (dark and light,
  desktop and iPad sizes, English and German; fonts bundled so images are
  the same on every machine), `app/integration_test/` (gestures, shortcuts,
  whole flows in the real app window against the built-in simulated amp).
- **Where they run**: widget, flow and golden tests run in the existing
  Linux CI job (`flutter test`) on every PR. `integration_test` needs a
  desktop or iPad target and runs on the Mac runner or by hand before UI
  merges, like the platform builds (CI rules). Tests against the firmware
  emulators stay engine tests (`--tags emulator`); the UI is tested against
  the simulated amp, which is deterministic.

---

## 16. Open points that affect the UI

Tracked with the project's hardware open items; until confirmed the UI uses
the stated fallback.

| Point | Fallback in the UI |
|---|---|
| Where the signal level is tapped | one meter labelled "Signal" |
| Temperature unit, V/A accuracy, refresh rate | unit glyph `°`, poll 5 Hz, "latest" values |
| Change notices on the newer platform | periodic re-read on both platforms |
| Payloads of single commands for priorities, rotary lock, names, source | written only through the verified import (older platform); listed as not applied after a newer-platform import |
| Real timings (offline 3.5 s, ACK wait, import and recall settle) | values observed against emulators |
| Discovery IP problem flag on a valid static IP | hint only, never blocks opening |
| Network setup: apply timing, persistence, DHCP without a server | found at the new address = proof; otherwise the previous setup is sent back (9.1) |
| Switch-over threshold unit | dB, labelled |
| Number of scene slots | as reported by the directory read |
| Dynamic EQ point meaning | hidden unless "show unconfirmed functions" |
| Bridge: which channel's settings apply | confirm dialog, both shown |
| Stored channel links applied by firmware? | read-only display |
| Peak limiter race on real hardware | unverified badge + write again |
| All value ranges | `ChannelLimits` / `FilterLimits` placeholders |

---

## 17. Changes against the external draft

- PEQ slots are 2–9 in the UI (1–8 internally); slot 1 = HP, slot 10 = LP.
- Filter slopes: 18 and 36 dB/oct exist **for Butterworth only**; Bessel and
  Linkwitz-Riley have 12/24/48. No combinations outside the documented list.
- FIR: no "48 kHz" claim (sample rate assumed, labelled); bypass byte
  1 = bypassed; files can carry FIR; FIR is independent of device scenes.
- Class warning is device name vs. expected class, not vs. load.
- One signal meter per channel instead of input and output meters.
- One switch-over threshold per priority chain, gain matching per source.
- Output mode and load are **per channel**, not per amp.
- Dynamic EQ: 3 crossover frequencies → 4 bands, not "3 frequencies per band".
- Group PEQ is not a separate layer on the device: a group reserves 1–4 PEQ
  bands (default 2) in each member; bands already in use are never
  overwritten, the conflict is shown to the user.
- Polarity on outputs only.
- Unverified (violet) and HP/LP (neutral) no longer share a colour; sending
  uses the accent instead of a third yellow/amber next to group and warning.
  Light-mode colours raised to at least 4.5:1.
- Sequence numbers only in the log.
- New states: telemetry stale, changed on device, locked by another
  controller; status code table for both platforms incl. over temperature and
  sleep.
- Noise gate threshold (dB, default −70) on the newer platform.
- New: show file with bind/diff, mute all, save-in-progress warning,
  dangerous-action table, capability-based hiding.
- Model names and vendor references removed from mockups.

---

## 18. Delivery plan (proposal)

One small PR per milestone, core prerequisites first. UI milestones run
against the fake device layer and the v118 emulator; each says what it proves.

**Core prerequisites**: all done (M6 PR #9, M7 PR #10, M8 PR #11, M9
PR #12, M10 PR #16; observed values PR #15).

| # | Milestone | Content |
|---|---|---|
| M6 | Discovery, heartbeat, device state | Discovery broadcast + manual IPs, device registry; heartbeat poll (5 Hz placeholder) and 92-byte parser with per-platform status mapping (7.3); observable per-device state (streams): online/stale/offline, telemetry, lock, job activity. |
| M7 | Parameter model and remaining encoders | Typed channel/device state from the image; verified writes for volume, mute, delay, polarity, matrix, source, priorities, gain matching, names, standby, rotary lock, bridge, load, noise gate, channel bypass, scene name, all through `ChannelLimits`; per-parameter sync state; periodic re-read with `changed on device` detection. |
| M8 | FIR and files | FIR read/write/remove/bypass with tolerance read-back; .sd file form with FIR blocks and trailer; scene directory read, save, delete. |
| M9 | Newer-platform adapter | 2687-byte state codec, noise-gate threshold, change and import notices, output mode via single command with read-back, v118 → v119 file conversion. Depends on the running v119 emulator work. |
| M10 | Show file | JSON show file, offline editing model, binding to discovered amps, diff, send/take. |

**UI milestones:**

| # | Milestone | Needs |
|---|---|---|
| U1 | App shell, theme tokens, state widgets (`SyncParameterField`, badges, meters, `unconfirmed` glyph), event log, fake device layer + demo mode, localisation setup (EN/DE ARB), settings skeleton, About with `showLicensePage()`, UI lock, golden test setup | M6 |
| U2 | Fleet overview with telemetry, quick mute/volume/standby, discovery list (MAC, status, IP flag) and manual IPs, connecting/empty/permission states, mute all | M6, M7 |
| U3 | Channel workspace: input & routing, levels/delay/polarity, matrix | M7 |
| U3a | Shell and design language (addendum section 12): sidebar, inspector, tokens v2, show as project with autosave, start screen, inline renaming, mute all, undo foundation | U3 |
| U4 | Filters & EQ graph, HP/LP/PEQ editors, FIR panel | M7, M8 |
| U5 | Dynamics & protection: limiters with expected voltage and class check, unverified peak + write again, noise gate, output mode dialog, device settings | M7 |
| U6 | Groups with reserved PEQ bands, conflict handling and per-member retry | M7 |
| U7 | Presets & files, show file and offline mode, binding status, multi-amp send, show scenes, autosave/recovery | M8, M10 (M9 for the newer platform) |
| U8 | Network setup of newer-platform amps (DHCP / static, confirm, way back by broadcast), section 9.1 | M11 |

Status (December 2026): U1–U8 are done (PRs #19–#41), followed by the
tools package (channel copy/paste, crossover view, power class and bridge
display, speaker presets; PRs #42, #43, #45), error handling F1a/F1b
(PRs #28, #31) and the app end-to-end test part 1 (PR #44). See
[CHANGELOG.md](CHANGELOG.md) for the details of each step. Next: the design update page
by page, then the polish pass and a hardware check of the open points
before the first runnable release `v0.1.0`.

---

## 19. Revision after M6–M10 (December 2026)

Checked against the core on `main` after M10 and the live observation of
another controller program against the emulators.

- New principle: connecting is read-only (section 1).
- Discovery list with MAC key, status, address mode, IP problem flag,
  4 s refresh, empty state; manual loopback IPs for the emulator bridges.
- Device states: `connecting`, offline after 3.5 s (was 5 s), parameter state
  `no answer`; re-read after offline or background.
- Newer platform: status codes 3/4/10 as observed, input clip flag, limiter
  sign; change notices are no longer assumed (re-read on both platforms);
  frames on channel `0xFE` ignored.
- Import of older-platform files on the newer platform: firmware conversion
  (default) or literal; removed the promise to write priorities and rotary
  lock with single commands afterwards (payloads unknown).
- FIR: quantised read-back, name from the file name.
- Show file: binding status, multi-amp send, take from device with undo, show
  scenes, autosave and recovery.
- New: demo mode, UI lock, settings (14.1), About with `showLicensePage()`
  (14.2), localisation EN/DE (14.3), `unconfirmed` glyph and hardware check
  status page, optional output-level column, accessibility additions, denied
  network permission and iPad background handling, factory reset excluded.
- Delivery plan: M6–M10 done; U1/U2/U7 scope extended.
