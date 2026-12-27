# UI design addendum

Status: accepted by the product owner, December 2026. Extends
`doc/ui-spec.md`; where the two differ, this addendum wins and the spec
section is named. All protocol facts, ranges and evidence tags stay as in
the spec.

Design rule: the app offers only what the device is proven to do. Values
the app computes itself (curves, phase, summation, calculators) are allowed
and labelled `computed`. Anything else waits for the hardware check.

Mockups (static Flutter renders with demo data, not wired to the app) are in
`doc/design/`. They show principles and layout; exact pixels are decided in
the implementing milestones.

| Picture | Shows |
|---|---|
| `compare_today_vs_new.png` | the U2 overview today next to the same data in the new design language |
| `start.png` | start screen (section 4.1) |
| `overview_create_group.png` | overview with multi-select and "Group from selection" (sections 4.2, 6) |
| `amp_page.png` | amp page with speaker preset and block chain (section 4.3) |
| `live_page.png` | fixed live page built from groups (section 5) |
| `scenes.png` | show scenes with hold-to-recall sheet (section 7) |
| `overview.png`, `channel_eq.png`, `live_page_styled.png` | design language reference (section 9) |

---

## 1. Decisions

Decided December 2026:

1. **Three storage terms for users:** *Show*, *Scene*, *Speaker preset*.
   Device scene slots (spec 8.1) and `.sd` files (spec 8.2) stay as tools on
   the amp page (`Device › Tools`), not in the main flow.
2. **Show scenes are recalled through device slots.** When a show is sent
   to the amps, every show scene is also stored in a fixed device slot of
   each amp. Recall during a show uses the device's own scene recall, not a
   full import. Whether recall interrupts audio is [open]; until confirmed
   the recall sheet says so (section 7).
3. **Every session is a show.** On first start the app creates
   `Untitled show`, autosaved every 30 s (spec 8.3). Labels, locations,
   groups, scenes and the live page always live in a show.
4. **Demo moves to the menu; offline is a show state.** The top bar no
   longer has a `Live | Offline | Demo` switch (spec 3.1). It shows the
   connection state of the show (`Connected to 4 amps`, or the `OFFLINE –
   nothing is sent` frame when no amp is bound). Demo opens as
   `Open demo show`.
5. **At most one group per channel** in v0.1.0, so relative group faders
   stay easy to read.
6. **Fixed live page.** The live page is built from the groups; there is no
   page editor in v0.1.0 (section 5).
7. **Operating modes `Setup` and `Operate`** (German: Einrichten / Betrieb).
   `Live` remains the word for a connected show only.
8. **New design language** (section 9) replaces the visual parts of spec 11
   where they differ.

## 2. Principles added to spec section 1

- **One action, one place.** Every function exists once, always in the
  same place.
- **Progressive disclosure.** The live page and overview show what is needed
  during a show; parameters sit one level deeper on the amp page.
- **Direct manipulation with exact entry.** Drag faders and curve points;
  every value can also be typed; `Shift` / two fingers for fine steps.
- **Undo for everything the app wrote** (section 8).
- **No checkmarks that claim more than the device proves.** Block states
  are `factory`, `changed` and `locked by preset`, never "done".

## 3. Shell

Three columns, as in professional desktop apps:

| Area | Content |
|---|---|
| Sidebar | Show: Live page, Overview, Scenes. Amps (status dot, location, `+` opens discovery). Groups (relative level, `+` new group; order here = order on the live page). Bottom: operating mode `Setup / Operate`. |
| Top bar | Screen title and show name, sync summary (spec 3.1), undo/redo, connection state, mute all (section 8), UI lock, inspector toggle |
| Centre | the selected screen |
| Inspector | details of the selection: channel (level, delay in ms and m, polarity, mute, small response curve, block chain) or group (members, group EQ) |

On iPad landscape the inspector can be collapsed; in portrait it becomes a
bottom sheet. Windows uses the same layout with an opaque sidebar and no
platform-specific chrome.

**Next-step hint:** a single line at the bottom of the work area
(`Next step: build the live page from your 5 groups`), never a dialog.
Setting `Show next-step hints`, default on.

## 4. Screens

### 4.1 Start

`New show` (empty or from a template: Top/Sub, Monitor), `Open show`,
`Find amps` (creates a new show). Recent shows with amps, groups and scenes
count. `Open demo show` as a small link. App name and icon are placeholders
until the product owner decides them.

### 4.2 Overview (spec 4)

Unchanged in content. Changes:

- Amp cards grouped per amp, channel rows with group tag, meter with peak
  marker and threshold mark, GR, Vpk, temperature, status, volume, mute.
- **Inline renaming:** double-click (iPad: long press) on an amp or channel
  name; location field in the amp header. Open since U2.
- **Multi-select** (⌘/Shift-click; iPad: `Select`) shows an action bar:
  `Group from selection`, `Add to group`, `Copy`, `Cancel`.
- A problem badge (for example `Limiter active · Wedge 1`) jumps to that
  channel on the amp page.

### 4.3 Amp page (replaces the channel workspace header of spec 5)

Top to bottom:

1. Channel selector `In 1–4 | Out 1–4`, `Device` (device settings of
   spec 4: output mode, load, bridge, standby, rotary lock, scene name and
   `Tools`: device scene slots, `.sd` import/export), `A | B`, `Copy`.
2. **Speaker preset bar** (outputs): current preset, `Choose from library`,
   `Unlock` (Setup mode only).
3. **Block chain**: Input → Matrix → HP/LP → PEQ → FIR → Limiter → Output.
   Each block shows one summary line, its state and a lock when it belongs
   to the speaker preset. Click opens the block below.
4. The open block (spec 5.1–5.5).

Input channels have a shorter chain: source and priority, level, HP/LP,
PEQ, delay.

### 4.4 Speaker presets

A named package of HP/LP, FIR, limiters and optionally output PEQ for one
speaker type. Kept in an app library and copied into the show. Applying a
preset writes through the normal verified writes and marks those blocks
`locked by preset`.

- The lock is **app-side only**; the device does not know it. Changes on the
  device or from another controller are reported as `differs from preset`
  (spec 7.4).
- Unlocking needs Setup mode and is logged.
- FIR is part of a speaker preset although it is not part of device scenes
  (spec 5.4).

## 5. Live page (fixed)

Built from the show's groups; one column per group in sidebar order.

| Element | On the page |
|---|---|
| Group fader (relative, spec 6) with level and GR meter, value, `confirmed` | yes |
| Group mute | yes |
| Amp status strip (problems in words) | top |
| Scene buttons | bottom, recall as in section 7 |
| Mute all, UI lock | top bar |
| Group EQ and members | inspector of the selected group |

Not on the live page: crossover, limiters, FIR, delay, output mode.

- Channels without a group do not appear; a hint line says how many and
  offers `Create group`.
- No groups: empty state with groups suggested from channel names.
- More than 8 groups: horizontal paging; iPad shows 4–5 per screen.
- Optional `Master` fader (all grouped channels, relative), off by default.
- iPad: faders at least 48 pt wide, `−1 dB / +1 dB` buttons, double-tap for
  numeric entry.
- User-defined pages (several pages, free layout) come after v0.1.0 if
  users ask for them.

## 6. Groups (adds to spec 6)

Creating a group:

- Overview: select channels, `Group from selection`. The name is suggested
  from the channel names (`Sub L1, Sub L2 … → Subs`).
- Sidebar `+` next to Groups, or drag channels onto a group.
- First start: groups suggested from channel names, user confirms.

Group EQ uses 2 reserved bands by default; the band count is only shown in
the group settings. Conflicts appear when they occur (spec 6).

## 7. Scenes (replaces the user-facing parts of spec 8.1 and 8.3 scenes)

- One list: `Scenes of the show`, with `Save current state as scene`.
- Each entry: name, scope (amps), saved time, `stored in n amps · slot k`,
  number of differences to the current state, `Recall` / `Update`.
- Sending the show stores every scene in its fixed slot on every amp
  (device scene save, spec 8.1, with the power-loss warning).
- **Recall sheet:** scene name, amps and number of differences, a short
  per-group list of what changes, a note while signal is present
  (`Whether recall interrupts audio is not yet confirmed on hardware`), and
  a press-and-hold button.
- After recall: peak limiter check (spec 5.5); all affected channels can be
  re-written in one step.
- Device slot list and `.sd` files: `Amp page › Device › Tools`.

[open] Interruption during recall, real slot count (24 / 40 from emulator
and analysis), slot numbering. If recall interrupts audio, the recall sheet
keeps a clear warning during a show.

## 8. Safety and undo

**Mute all** (replaces the 1 s hold of spec 3.1): compact button in the top
bar, press and hold **2 s** with a progress ring; releasing early cancels;
disabled while the UI lock is on. `Unmute` restores the previous mute
states instead of unmuting everything (channels that were muted on purpose
stay muted); same 2 s hold. Result per amp.

**Undo/redo** for everything the app wrote:

- Undo writes the previous confirmed value and verifies it like any other
  write.
- A fader or curve drag is one step.
- Scene recall, file import and FIR load can be undone with the same
  confirmation as the action.
- If the value was changed outside the app in the meantime (spec 7.4), undo
  asks instead of overwriting.
- History per show session; it ends when the app quits.

**A/B** per block (for example PEQ): B starts as a copy of A; switching
writes the other set with read-back; `Keep` takes one. The device has no
A/B memory: switching sends several writes in sequence and is not
guaranteed to be click-free. Not available for blocks locked by a speaker
preset.

## 9. Design language (replaces the visual parts of spec 11)

The look is calm, dense and precise: depth from layered surfaces, a strict
grid, custom-drawn controls and restrained motion. Inspired by professional
desktop apps; no third-party icons, fonts or brand elements are copied.

| Element | Rule |
|---|---|
| Grid | spacing 4 / 8 / 12 / 16 / 20 / 24 pt; table row 34 pt (desktop), 44 pt (iPad) |
| Radii | 7 pt controls, 10 pt tiles, 12 pt cards, 14 pt dialogs |
| Layers | canvas → card → floating; cards with a slight top-to-bottom gradient, a 1 pt highlight at the top edge and a soft shadow (18 pt blur, 8 pt offset) |
| Lines | hairlines as white at 5–8 % opacity instead of grey borders; dark edge between sidebar, centre and inspector |
| Colour | graphite neutrals, one accent, state colours only for state (spec 11.1 meanings unchanged); status dots with a subtle glow |
| Type | Inter for text; Inter Display (OFL) from 20 pt with tighter tracking; numbers in Inter with tabular figures instead of a monospaced font |
| Hierarchy | three text levels (primary, secondary, tertiary); column headers as small capitals with letter spacing |
| Controls | fader with a shaded cap, grip lines and scale; meters with gradient, peak marker and threshold mark; EQ with a glowing curve, numbered band handles, optional phase curve and a band strip with on/off switches |
| Icons | one licence-compatible icon set with a single stroke weight, rounded variant; no platform-only symbol fonts |
| Motion | spring animation 200–300 ms for opening and switching; 120 Hz where available; meters never animated; respects "reduce motion" |
| Haptics (iPad) | light tick at 0 dB and at range limits |
| Empty states | say what is missing and offer the next step |

**Superseded:** the app now uses the design v4 colours in
`app/lib/ui/theme/tokens.dart` (steel-blue accent). The table is kept as history.

Dark tokens v2 (light mode gets the same structure with its own values;
contrast rules of spec 11.1 stay: text ≥ 4.5:1, state colours ≥ 3:1):

| Token | Value | Role |
|---|---|---|
| `canvas` | `#0A0C0F` | work area background |
| `base` | `#101318` | inspector |
| `surface` | `#151920` (gradient to `#181D24`) | cards |
| `raised` | `#1B2028` | selected elements, fader cap |
| `text` / `text2` / `text3` | `#EEF1F5` / `#9BA4B1` / `#677180` | text levels |
| `accent` | `#34D3BF` | selection, own values, curve |
| `group` | `#6AA8FF` | groups |
| `ok` / `warn` / `error` / `hint` | `#34C77B` / `#FF9F43` / `#FF6B6B` / `#38C9E8` | state |

The values are starting points; they become theme tokens in U3a and are
checked against the contrast rules there. U3a result: `text3` is
`#828C9B` in the app, because `#677180` reaches only about 3.5:1 on the
cards; every other value is used as listed (test `shell_test.dart`).

## 10. Professional tools (computed in the app)

No new device functions; each is labelled `computed`.

| Tool | Shows |
|---|---|
| Exact response | magnitude from biquad maths, zoomable, cursor readout; sample rate 48 kHz assumed |
| Phase and group delay | second curve under the magnitude, including delay and polarity |
| Summation preview | sub + top of a pair with crossover, delay and polarity (electrical only) |
| Measurement overlay | text export from measurement software over the EQ curve |
| Delay in metres | ms ↔ m ↔ ft, speed of sound from temperature |
| Limiter calculator | Vrms ↔ W at the set load; suggestion from speaker power |
| Copy / paste channel | with a preview of the changes (open since U3) |

The real resolution of frequency, gain and Q and the value ranges are
[open] until the hardware check; inputs keep the placeholder ranges.

## 11. Later (not in v0.1.0)

- Guided mode: optional layer over the block chain that walks through
  system setup (patch, output, preset, polarity/delay, EQ, levels, save).
  Free jumping stays.
- User-defined live pages.
- Templates beyond Top/Sub and Monitor.
- Quick search (⌘K), PDF setup report, event log export UI.
- User tests with 3–5 engineers in demo mode before v0.1.0, with goals such
  as "lower the sub group by 3 dB in under 10 s without help".

Still to specify before or during U3a: component states for every control,
user scenarios, flow diagrams (first start to show, show day, fault,
offline then sync), per-platform screens with keyboard and gesture tables,
a DE/EN glossary. Product name, app icon and logo: product owner decision.

## 12. Delivery plan impact (spec 18)

| # | Milestone | Content from this addendum |
|---|---|---|
| U3 | as planned | — |
| U3a (new) | Shell and design language | sidebar, inspector, tokens v2, show as project with autosave, start screen, inline renaming, mute all with 2 s hold, undo foundation, next-step hint |
| U4 | EQ and FIR | exact response with zoom, phase/group delay, A/B |
| U5 | Dynamics and output | speaker preset bar, limiter calculator, delay in metres |
| U6 | Groups and live page | group from selection, fixed live page, summation preview |
| U7 | Scenes and files | show scenes stored in device slots, recall sheet, `.sd` as tool, speaker preset library, measurement overlay, copy/paste channel |
