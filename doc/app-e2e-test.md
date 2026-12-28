# App end-to-end test (part 1: app logic)

Every function of the app driven through the same controllers the screens
use (`AppController`, `Fleet`, `GroupController`, `SceneController`,
`ShowSyncController`, `ChannelClipboard`, `NetworkChange`, undo history),
without widgets. The UI is being redesigned; click-through tests of the
screens follow after the design update (part 2).

The same scenarios (`app/test/integration/e2e/app_scenarios.dart`) run on two
backends:

| File | Amps | Where it runs |
|---|---|---|
| `app/test/integration/e2e/app_sim_test.dart` | built-in simulated amps: 2 x v118, 1 x v119, simulated network; a part of the scenarios again with 10 % of the datagrams lost, 5 % doubled and all out of order | every CI run (Linux, about 100 s) |
| `app/test/integration/e2e/pages_emulator_test.dart` | the real pages, tapped and dragged headless, on emulated firmware: 1 x v118, 1 x v119 (scenarios of `app/test/ui/e2e`) | by hand or `emulator.yml` (about 25 min) |
| `app/test/integration/e2e/app_emulator_test.dart` | emulated firmware over real UDP: 2 x v118 (`127.0.0.2-3`), 1 x v119 (`127.0.0.30`) in one show | by hand with the emulators installed, or `emulator.yml` on the Mac runner (about 2.5 min) |

Emulated firmware is not hardware: see `doc/emulator_integration.md` for
what the emulators do not model. Where an emulator lacks a function, the
scenario checks the app's workaround instead (`Backend` in
`app_scenarios.dart`).

## What is covered

| Function | Scenario | sim | v118 emu | v119 emu |
|---|---|---|---|---|
| Discovery list, open by IP, read, state | `connect` | yes | yes | yes (health "error": the emulator reports every channel as fault, no power stage) |
| Every parameter the app offers as writable (single commands one by one, import-only fields per channel), confirmed by read-back and a fresh read | `parameterSweep` | yes | yes (all as single commands since E2; priorities not offered) | yes, after loading a preset |
| Erased memory (0xFF / NaN): one EQ field can be changed | `erasedBandEdit` | - | - | yes |
| Volume, mute, standby, mute all, restore mutes | `quickControls` | yes | yes | yes, except standby (E2E-9) |
| Undo / redo of own writes | `undoRedo`, `eqBands`, `groups` | yes | yes | yes |
| EQ bands (one undo step) | `eqBands` | yes | yes | - |
| Limiters in range, out of range refused with code, above class max refused, bypass, peak rewrite | `limiters` | yes | yes | yes |
| RMS auto, identify, device info (fn 71), network setup read | `deviceFunctions` | v119 | - | yes |
| Output mode 70 V and back | `outputMode` | yes | yes | yes |
| FIR load, read back, bypass, remove | `fir` | yes | yes | yes (taps read back as zero: load not verified, as documented) |
| Device scene slots: save, directory, recall, clear names | `deviceSlots` | yes | yes | save not stored: the app reports `SCENE_SAVE_UNCONFIRMED` |
| Preset files (.sd): export with FIR, import, verified | `presetFiles`, `loadPreset` | yes | yes | yes |
| Channel copy/paste between amps | `copyPaste` | yes | yes | - |
| Speaker preset with filters, limiters, level, delay and polarity: from one output to another amp of the same and of the other platform, no differences, one undo step | `speakerPresets` | yes | yes | yes |
| Undo of limiter and output mode | `engineUndo` | yes | yes | yes |
| EQ as FIR: FIR loaded, its bands off, one undo step | `eqAsFir` | yes | yes | - |
| A second controller: its change is shown and logged, undo asks instead of overwriting, both write at the same time | `secondController` | yes | - | - |
| Groups: relative volume, mute, group PEQ over amps of both platforms | `groups` | yes | yes | yes |
| Show scenes: store in slots, recall, go back | `showScenes` | yes | yes | yes (recall by verified import) |
| Work offline, edit, connect, send show | `offlineAndSend` | yes | yes | yes |
| Network setup: same setup again, found and read back | `networkSetup` | yes | - | yes (addressed to the amp: loopback has no broadcast) |
| Error codes: out of range, invalid name | `errors` | yes | yes | yes |
| HP in slot 0, then import-based functions | `highPassThenImport` | yes | yes (workaround E2E-1) | yes (workaround E2E-1) |

With packet loss (simulated amps only): undo and redo, EQ bands, limiters,
channel copy, speaker preset, undo of limiter and output mode, FIR, EQ as
FIR, groups, show scenes, offline work and send.

Not covered yet: discovery by broadcast and a real IP move (the emulators
do not apply function 4). The screens have their own tests
(`doc/ui-testing.md`).

## Findings (December 2026)

Emulator-level unless noted; confirm on hardware where marked.

| Id | Severity | Finding | Status |
|---|---|---|---|
| E2E-1 | high | Both emulated firmwares acknowledge a single Q command (34) to slots 0 and 9 but keep Q = 0 there; an import does store it. A HP/LP set from the EQ editor therefore shows "deviating", and on v118 the app's own preset validation (Q > 0 on enabled slots, milestone 5) then refuses the amp's state for every import: names, source, output mode, `.sd` export/import, show send, scene recall workaround. | workaround in this PR (Marvin 2026-12-11): slots 0/9 keep the stored Q (no Q command), Q = 0 accepted there; confirm on device that no HP/LP type uses Q |
| E2E-2 | medium | `Fleet.setLimiter` let a refused value (out of range, RMS auto on the older platform) escape as an unhandled exception instead of a failed result with its problem code, for example when pasting a v118 limiter (release above 32) onto a v119 amp. | fixed in this PR |
| E2E-3 | medium | v118: the rotary lock is offered as writable (import path), but the emulated firmware does not take it from an import; the write always ends "deviating". | done (E2 analysis, Dec 2026): v118 also has single command 17, the app writes the rotary lock with it on both platforms |
| E2E-4 | medium | Erased memory (NaN floats): any change of an EQ band was refused, because NaN never equals itself and the erased fields counted as changed. | fixed in this PR |
| E2E-5 | medium | Erased memory: gain matching level and delay share one command; the routing panel sends one field and the core refuses it ("set it together"). The user cannot fix the value from the UI. | done (cleanup 1): an erased partner is sent as 0 |
| E2E-6 | medium | Two open amps with the same MAC are merged into one show amp (capture treats the same MAC as an amp that moved, even while both answer). `SHOW_MAC_DUPLICATE` exists but is never raised. Whether real amps can share a MAC is not known. | open; proposal: move only when the old address no longer answers, else report the duplicate |
| E2E-7 | low | After an own import or FIR transfer the amp stays "locked" until the next heartbeat; a write in that window returns without sending and without a problem. Same right after `Work offline` until the stand-ins are read. | done for imports and transfers (E2 PR): the session reports the end of an exclusive job at once and the monitor publishes it; the controls stay disabled until the stand-ins are read after `Work offline` |
| E2E-8 | info | v119 emulator: every channel reports "protect / fault" (no power stage), so the amp shows as error while it is fully controllable. | emulator artefact |
| E2E-9 | open | v119: the emulated firmware acknowledges the standby command (15), with status 0 as well as 1, but keeps the stored value; a full state import does store it. The app says that standby was not confirmed. Whether a real amp switches cannot be told from the emulator (no power stage). | open, check on a real amp |
