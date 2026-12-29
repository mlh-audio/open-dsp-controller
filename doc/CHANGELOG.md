# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Entries are grouped by milestone until the first release (`v0.1.0`); version
tags start with that release.

## [Unreleased]

### CI: Apple builds of `main` on the self-hosted Mac

- After a merge to `main` the iOS and macOS builds run on the self-hosted
  Mac. GitHub often had no free hosted Mac, and the cancelled jobs marked
  `main` as failed. Pull requests keep using GitHub-hosted Macs and never run
  on the self-hosted one.

### Flutter project in `app/`

- The Flutter project moved into the folder `app/`, so the top of the
  repository only holds the README, the licence files and the documentation.
  Run all `flutter` and `dart` commands in `app/`.
- Workflows, ignore rules and documentation follow. No app code changed.

### Every page operated against the amps

- New tests operate every page by tapping, dragging, holding and typing, on
  both platforms and in a Mac and an iPad window. After each step the whole
  memory of all simulated amps is compared: the operated value must be there
  and nothing else may have changed; undo and redo are checked the same way.
  The page scenarios also run on the firmware emulators.
- A crawler taps every control on every page, menu and dialog and looks for
  errors.
- Fixed: a fader at its end stop could only be grabbed on the inner half of
  the thumb.
- Fixed: undo got stuck when the previous value lay outside the range of the
  app (set by other software). The step is now skipped with its own message,
  and older steps stay within reach.
- Fixed: quitting while a scene is being saved no longer raises an error.
- Found, open: the emulated newer platform (v119) acknowledges the standby
  command but does not store it; the app says that it was not confirmed. To be
  checked on a real amp (E2E-9 in `doc/app-e2e-test.md`).

### Tidier front page of the repository

- `CLAUDE.md` moved to `.claude/CLAUDE.md`, this changelog to
  `doc/CHANGELOG.md`. Contents and rules are the same.

### README with a tour of the app

- The README shows the app page by page, with pictures from the demo show and
  a short description of what each page does.
- Architecture, tests, CI and repository rules moved to `doc/development.md`.
- `tool/screenshots/readme_screenshots_test.dart` makes the pictures again
  after a UI change.

### Design review: small leftovers

- "Correct the phase of the crossover": curve and warnings sit beside the
  choices, so the whole curve is visible at 1280 × 800. Narrow windows keep
  them below each other.
- Crossover and PEQ pages offer "Phase" only once in the tool row. Drawing the
  phase over the curve is in the "…" menu; while it is on, a button in the row
  shows it and turns it off.
- A lost load is a warning everywhere: orange, with a warning sign and "Load
  lost", as in the problem list. The overview showed it in red as "No load".
- The inspector shows the voltage in Vp like all other pages.
- Headings in the problem list and its details are no longer in capitals.
- The next-step hints are full sentences and say where to click.

### More room for the EQ curve

- A divider under the curve of the crossover and PEQ pages: drag it (or use
  the arrow keys) to give the curve more or less height. The app remembers it
  for all channels; a double click goes back to the standard height.
- "Large curve" fills the page with the curve. The list folds into one row
  with the band numbers, on/off, type, frequency, gain and Q; the crossover
  page keeps one row per filter. In a small window the page scrolls to the
  curve.
- The curve of the PEQ page starts higher. In a small window the band list
  scrolls a little; from about 900 points of window height all 8 bands fit.
- While a handle is dragged, the fields of the band show the dragged values.

### Design review: room for the EQ, clearer hold buttons and fields

- Crossover and PEQ pages: one row of tools instead of three, the legend sits
  in the graph, and the graph grows with the window. At 1280 × 800 the curve
  and all 8 bands (or both filter cards) are visible without scrolling.
- iPad in portrait: all 8 bands fit side by side, and each band switch has a
  touch area of 44 × 44 points.
- Buttons that need a 2 s hold are filled: red where speakers may be damaged,
  blue for the rest. All of them now say "Hold 2 s"; three did not.
- Values that can be changed look like fields everywhere, also when they are
  not being edited. The whole number stays visible while typing.
- Visible again: check marks on the chips for pasting a channel, the "M" of a
  partly muted group in the light theme, and the label of the button that
  deletes a scene.
- English texts: "switch off" instead of "turn off" for limiters, and the same
  spelling on all hold buttons. Four unused texts are gone.

### Phase correction of the crossover by FIR

- "Correct crossover phase …" in the "…" menu of the output crossover page and
  of the FIR page: a FIR per way takes back the phase of its high-pass and
  low-pass. The filters stay on in the EQ; slope and level stay as they are.
- Latency 5.33 or 9.33 ms. The dialog shows the phase before and after and what
  is left over. Filters that 512 taps cannot follow are not proposed: 24 dB/oct
  works from about 80 Hz, steeper or lower ones do not.
- "Keep the timing between all outputs" delays the other outputs of all amps in
  the show to match. A second correction does not delay them again.
- Warns when two ways would cancel at the crossover afterwards, or get louder.
- FIRs, bypass and delays are one undo step. If an amp does not confirm a part,
  everything goes back to the state before.
- Computed, and tested against simulated amps and the firmware emulators only,
  not on an amp. Loading a FIR is not proven for the newer platform: its emulator
  does not return the taps.

### Phase over the EQ curve

- Crossover and PEQ pages of the outputs: "Show phase" draws the phase of the
  curve over it, with its own axis (±180°) on the right. The read-out under the
  mouse names it too. The setting holds for all channels while the app runs.
- It is the phase of the drawn filters alone, without delay, polarity and FIR.
  The phase of the whole path keeps its own view.
- Computed, not measured.

### Sources, backup switch and parallel outputs

- Newer platform: the connections offered follow the interface digit of the
  amp's name (none, AES, Dante or both). Before, an amp without a card was
  offered AES and "Automatic".
- "Backup" in the switch on signal loss is an on/off switch. The app treated
  it as a third source and could write a value the amp does not know.
- A source value of 4 or 5 is read as "Automatic" with the active source
  instead of an unknown source.
- A pair of outputs set to parallel is shown as that, not as stereo.
- Dynamic EQ points are checked for range and order before they are sent.
- All of this comes from the vendor software and the firmware emulators, not
  from an amp.

### List of found amps reads the amp's answer correctly

- The list called an amp "network offline" when its vendor code was not 06.
  That byte is the vendor code, not a network state; the label is gone.
- An amp with an IP problem is also recognised while it blinks for
  identification. Before, the warning and "Set up network" disappeared then.
- Newer platform: the list shows the name given to the amp and whether its
  address is static or from DHCP.
- Decoded with both firmware emulators, not on an amp.

### EQ curves match what the amp really does

- The computed curves were compared with the filters both firmware emulators
  set, for every filter type (not on hardware). Three were wrong and are
  right now, within 0.2 dB from 40 Hz up:
  - Shelves: the amp takes Q as the shelf slope, not as resonance. The curve
    was off by 0.5 dB in common settings and by up to 6 dB with a high Q.
  - Bessel 24 and 48 dB: the amp uses the 12 dB section two and four times.
    The curve was off by up to 2 and 7 dB around the corner.
  - First-order allpass: the phase was off by up to 11 degrees in the treble.
  "EQ as FIR" uses the same curves and changes with them.
- Shelf Q goes up to 1.25. Far above that a shelf rings without limit, so a
  band that is turned into a shelf gets a lower Q first, and an active shelf
  that rings is not sent.
- All EQ fields offer the ranges the core checks: ±24 dB, 20 Hz to 20 kHz.
  Some still said −30 to +15 dB and 10 Hz to 24 kHz.

### Polish: cut texts and small type

- Overview: a level such as −12.0 broke into two lines while the row was narrow;
  it now stays on one line.
- Crossover, PEQ and output pages with a compared output no longer run out of the
  smallest window (1024 x 700).
- Group page: the limiter text of a member is short where the column is narrow
  instead of cut; the dBFS value under the meter is larger.
- "Crossover" fits its tile next to the lock, the gain reduction bar of the
  limiter page shows its track, the scenes table has no empty "Saved" column.
- New test for the smallest window with the real fonts.

### End-to-end test: speaker presets, packet loss, second controller

- The end-to-end test also covers speaker presets with level, delay and
  polarity, undo of limiter and output mode, and EQ as FIR, on the simulated amps
  and on the firmware emulators.
- On the simulated amps, eleven scenarios run again with 10 % of the datagrams
  lost, and one runs with a second controller changing the same amp.

### Earlier versions of a show, all shows in one file

- "Earlier versions …" (row menu on the start screen, Show menu): the app keeps
  the content a save replaces, at most every 10 minutes, the last 20 and before
  that one per day for 30 days. Opening one opens the show offline, nothing is
  sent, and the current content is kept as a version. It also brings back a show
  whose file is missing or damaged.
- Settings → Shows: export all shows into one file and import them on another
  computer. Import adds what is missing and never replaces a show.

### Menus on the iPad

- The same menus as on macOS and Windows in the menu bar of iPadOS and in the
  overview that a held ⌘ key shows. Cut, copy and paste stay the system's own.
  Built by CI and tested up to the system interface; not yet tried on an iPad.

### Menus and keyboard shortcuts

- The menus Show, Edit, View, Amp, Control and Help: in the menu bar on macOS
  (with the usual app and window entries) and as a bar at the top of the window
  on Windows. What is not possible right now is grey, not hidden.
- New shortcuts (macOS / Windows): new show ⌘N, open ⌘O, save ⌘S, save as
  ⇧⌘S, close ⌘W, pages ⌘1 to ⌘3, sidebar ⌃⌘S / Ctrl+Alt+S, inspector ⌥⌘I,
  problems ⌥⌘0, copy and paste channel values ⌥⌘C / ⌥⌘V, find amps ⇧⌘F,
  read again ⌘R / F5, rename F2 (Windows), full screen ⌃⌘F / F11. On Windows
  Ctrl takes the place of ⌘ and Alt of ⌥.
- No shortcut changes the sound directly. "Restore mutes" in the menu asks with
  the same 2 s hold as the red bar. Operate and Locked grey the entries that
  the pages block, too.
- While a text field has the focus, undo, copy and paste belong to the field,
  and AltGr characters such as "}" are typed instead of running a shortcut. On
  macOS only the ⌘ shortcuts are taken now, not the Ctrl ones.
- The sidebar can be hidden on wide windows.
- Settings from the macOS menu also open while no show is open.

### Speaker presets with level, delay and polarity

- A speaker preset can carry the output's level, delay and polarity, for the
  ways of a multi-way speaker. When saving, the dialog shows the current values;
  a delay or an inverted polarity is proposed, the level is not.
- They are starting values: sent when the preset is applied (part of the same
  undo step), free afterwards and never counted as "differs from preset".
- The library dialog says when a preset would raise the level.
- Older preset and show files still open; the new fields are optional.
- Saving a preset reads the output's FIR first, so it can be included without
  opening the FIR page before. The unused Q of a high- or low-pass no longer
  counts as a difference.

### EQ as FIR

- FIR page and PEQ page (outputs), "…" menu: "EQ als FIR übernehmen …" makes a
  FIR from chosen EQ bands, linear phase or with the phase of the EQ. All 512
  taps are used. The dialog draws the EQ and the FIR and names the largest
  deviation; bands too low or narrow for 512 taps are not proposed.
- Loading it switches the FIR on, switches the bands off (so they do not work
  twice), and on request delays the amp's other outputs by the 5.33 ms latency.
  All of it is verified and one undo step. Taking an active high-pass out of the
  EQ needs the red 2 s hold.
- FIR page: save the loaded FIR as a text file, one coefficient per line.
- The curves come from the app's computed filter model, not from a measurement.

### EQ: reset and files

- PEQ page, "…" menu: reset the parametric bands (flat and off, one undo step).
  The crossover, bands of a group EQ and bands locked by a speaker preset stay.
- Save a channel's EQ as a file (`.dspeq`) and open it on any channel. Opening
  asks what to take over, like a paste; the crossover only when asked for.
- Pasting or opening an EQ that switches an active high-pass off asks with the
  red 2 s hold.

### Undo for everything that is written to an amp

- Undo and redo now also cover limiters, the output mode (with the high-pass
  the newer platform moves along with 70 V) and the FIR filters. Each value goes
  back through its own engine and counts only when the read-back matches.
- Applying a speaker preset is one undo step: filters, limiters, FIR, the
  preset binding and the speaker limit go back together. So is pasting channel
  settings, into any number of channels, limiters included.
- Before a FIR goes back, the amp's current FIR is read: one loaded from
  elsewhere is not overwritten without asking.
- An undo or redo that can harm a speaker (limiter off or above the speaker
  limit, high-pass off, filters bypassed, output mode, FIR off) asks with the
  same red 2 s hold as the change by hand.
- The undo and redo buttons name the step in words instead of parameter names.
- A quantised FIR read-back no longer shows as "differs from preset".

### Value ranges

#### Changed
- The editors offer the ranges the original PC software offers (seen against
  the emulators, not on an amp): delay up to 100 ms on inputs and 20 ms on
  outputs (was 1000 ms), EQ gain ±24 dB (was −30 … +15), filter frequency
  20 Hz … 20 kHz, RMS release 2 … 32 × attack, peak decay 20 … 1000 ms, load
  up to 999 Ω, source matching ±18 dB and 10 ms. The level stays at +12 dB
  at most.
- Values already stored in an amp, a `.sd` file or a show file keep the wide
  ranges (`ChannelLimits.stored`, `FilterLimits.stored`), so they still can
  be read and sent.
- 70 V and 100 V are greyed when the amp reports a lower maximum voltage.

### E2: single commands instead of a full import (older platform)

Emulator analysis E2 (Dec 2026, report outside the repository): the older
platform's firmware takes single commands for source, analog input, source
matching, source and speaker names, rotary lock and bridge, with the same
state bytes, DSP words and EEPROM bytes as a full import of the same value.
A full import rewrites the whole DSP state (about a second with read-back,
all peak limiters rewritten); these changes no longer need one.

#### Changed
- v118: source (11), analog input (79), source matching (62), names (77),
  rotary lock (17) and bridge (50) are written by verified single commands.
  Bridge (50) also on the newer platform. The UI still only shows the
  bridge (meaning of 0/1 to be confirmed on a device).
- v118: the input priorities and the source "Automatisch" are no longer
  offered (the firmware stores the priorities but never reads them). The
  Quelle page has no "An Amp senden" bar any more; every change is sent at
  once on both platforms.
- The scene name is read only (the firmware sets it on recall).
- The built-in simulated amp models the v118 single commands and keeps its
  rotary lock byte on import, like the v118 emulator.

#### Fixed
- E2E-3: the rotary lock can be set on v118 (it was shown as read only,
  because the firmware does not take it from an import).
- E2E-7: after an import or FIR transfer the amp is controllable at once,
  not only after the next heartbeat.

### Bug hunt and calmer pages

#### Fixed
- Undo of a group EQ change also brings back the group's own EQ. Undo of
  "delete group", "remove channel" and "remove amp" only touches what that
  step changed; groups made since then stay.
- "Zurück zum vorherigen Stand" after a scene recall restores the groups
  too, and groups follow a recall only if at least one amp took it.
- Mute all: restoring while no amp answers keeps the remembered state; a
  single unmute meanwhile stays, and the red bar counts outputs that are
  loud again.
- An edit made while the show is being saved is no longer lost.
- A scene that bridges the filters of an output with a high-pass is named
  as dangerous before the recall.
- Ids of deleted groups are never used again, so an old scene cannot move
  an unrelated new group.
- Bridge state was shown the wrong way round: the amp stores 0 for bridged
  and 1 for stereo (seen in the vendor software, not yet checked on an amp).
- A peak limiter that could not be checked reads "Peak-Limiter nicht
  geprüft" instead of "Werte weichen ab".
- Group page no longer overflows in a narrow window; cut texts on the
  overview, live, scenes, groups and amp pages.

#### Changed
- Explanations moved behind small "i" and "?" marks (hover or tap), each
  fact stands once per page. Warnings, consequences of dangerous steps and
  the hold buttons stay visible.
- Speaker preset row of the output pages is now one menu button.
- "Nächster Schritt" shows on the overview only.
- Unused texts removed.

### Repository tidy-up and CLAUDE.md

#### Added
- `CLAUDE.md`: project rules, commands and architecture for Claude Code.

#### Changed
- The engine tests that lay loose in `test/` moved to `test/core/`,
  `problem_flow_test.dart` to `test/app/`. No test changed.
- Docs: outdated colour and type tables marked as such, old paths of the
  simulated amp corrected, unused runner no longer mentioned.

#### Removed
- Unused code without callers: `UndoHistory.redoCount`, `Biquad.unity`,
  `runTime` of the device info (the minutes stay), `PresetV119.reservedLength`
  and `PresetV119.ignoredFields`.
- Template comments in `pubspec.yaml`.

### R11b: settings

Design v4 step R11, settings part (DECISIONS 10; mockups mac_54, ipad_44).

#### Added
- "Netzwerk für die Amps" (gap A6): Automatisch searches on every
  connection (255.255.255.255 plus the subnet broadcast of each
  connection), or one chosen connection only (its subnet broadcast). Shows
  what was found ("Ethernet 192.168.1.10 · WLAN 10.0.0.23") and warns when
  the chosen connection is gone. Connections are read again every 10 s.
  Network setup writes keep 255.255.255.255. Native channel
  `open_dsp/system` on macOS, iPadOS and Windows gives address and prefix
  length (`lib/app/host_system.dart`).
- iPad: "Bildschirm anlassen, solange eine Show offen ist" (default on).
- Speaker presets: export the library to a file and import it on another
  computer or iPad; identical presets are skipped, taken names get "(2)".
  "Bibliothek" opens the library to look through and delete.
- Diagnose: "Diagnosedatei speichern" also here.

#### Changed
- Settings page in two columns of grouped rows (one column on narrow
  windows and the iPad upright): Allgemein, Netzwerk, Bediensperre,
  Sicherheit beim Senden, Lautsprecher-Presets, Diagnose, App. Theme as a
  segmented control, language "Wie System (Deutsch)".
- Showing functions not yet checked on an amp asks once before it turns on.
- No inspector on the settings page (it has no channel).

### CI: Apple builds on GitHub-hosted runners

#### Changed
- "Build iOS" and "Build macOS" run on GitHub-hosted macOS runners
  (`macos-15-intel`) instead of the self-hosted Mac runners; free for public
  repositories. They now also run for pull requests, like the Windows
  build, and use the Flutter SDK cache. The arm64 runners were never
  acquired (capacity) in Dec 2026.
- UI tests in the real macOS window: own job "macOS UI tests" on the
  self-hosted Mac, only on request (Run workflow, `mac_ui_tests`). On the
  hosted Intel Macs the test app did not start. The same flows keep
  running headless on Linux for every PR.
- Emulator workflow: automatic runs after pushes to `main` are off by
  default; they run only by hand, or after setting the repository variable
  `OPEN_DSP_EMULATOR_AUTORUN=true`. The firmware stays on the self-hosted
  Mac.
- Docs (README, `doc/ui-testing.md`, `doc/emulator_integration.md`) updated.

### R9b: add an amp by IP, remove an amp from the show

Design v4 step R9, second part (DECISIONS 16, mockups mac_60d/e/f).

#### Changed
- "Amp per IP-Adresse hinzufügen" checks the address first ("Prüfen"):
  an answering amp shows its firmware (and inputs/outputs when its name
  carries them) and "Die App liest den Amp nur. Es wird nichts gesendet.";
  an amp that does not answer can still be added ("Trotzdem hinzufügen"),
  the app connects as soon as it answers. An address already in the show
  is refused before asking. Checking sends nothing.
- "Aus der Show entfernen" lists what the show loses (inputs and outputs
  with names and prepared values, group memberships per group, scenes
  that then no longer contain the amp) and says nothing changes on the
  amp. Normal button instead of a red one: the removal is one undo step
  (⌘Z / Ctrl+Z) that brings back the amp, its group members, its scene
  entries and slot marks, pending values and its mute-all record.

### R9a: amp page, memory slots and .sd files

Design v4 step R9, first part (DECISIONS 5, 10, 16): the amp page as
agreed in the page review.

#### Changed
- Amp page in sections: "Amp" (name in the show, Standort, name in the
  amp, Identifizieren), "Amp-Daten", "Leistung und Brücke", "Netzwerk",
  "Bedienung am Amp" and "Speicherplätze und Dateien im Amp"; two columns
  on wide windows. Values the amp has not proven carry the violet "?".
- Power: maximum output voltage as the amp reports it, the datasheet value
  with "passt" / "weicht ab"; no gain-class names any more.
- Standby on and off with a 2 s hold that names the outputs carrying
  signal (`showStandbyDialog`, reusable).
- Network change: 2 s hold instead of a button. Older firmware shows the IP
  address only, the change button is greyed with "nur Firmware 1.19".
- .sd export always includes FIR (no checkbox). Import shows what changes:
  number of values, limiters raised and high-passes removed by channel
  name, FIR in the file, whether the power class matches. The hold is red
  when the file raises a limiter, removes a high-pass, comes from another
  power class or is taken 1:1.
- A file from firmware 1.18 on a 1.19 amp asks per file: "An diesen Amp
  anpassen (empfohlen)" or "Werte 1:1 aus der Datei übernehmen" (red hold).
  The setting for old files is gone from Einstellungen.
- Hold buttons of guard level 3 are red before the hold starts and stay
  one row with "Abbrechen".

#### Added
- Name in the amp (firmware 1.19): checked (max. 32 characters), written
  and read back.
- Memory slots: slots used by a show scene are tagged; saving over one asks
  first and keeps its name. Recall with a 2 s hold; when the recall raises
  a limiter or removes a high-pass, the app names it and offers
  "Zurück zum vorherigen Stand".
- "Alle Namen löschen" lists the names that go and the show scenes
  affected, in red, with "Show-Szenen danach gleich wieder speichern"
  (on by default). Only show scenes that match the amp's current state
  are saved again; the others are named and sent completely on recall.

### R10c: scenes page (design v4)

Design v4 step R10, part c (DECISIONS 8; mockups mac_52, mac_52b, mac_52c, ipad_42).

#### Added
- Scenes as one table: Szene, Platz, In den Amps ("4 von 4" / "3 von 4 ·
  Demo Amp 4 fehlt"), Unterschied zu jetzt ("2 Gruppenpegel", "6 Werte in
  3 Amps"; the active scene "n Änderungen seit Abruf" in orange),
  Gespeichert; header "3 Szenen · 4 Amps"; no inspector on this page.
- Active scene: "Aktualisieren" with a short confirm ("„X“ mit dem jetzigen
  Stand überschreiben?"); the other scenes "Abrufen …"; "…" = Umbenennen,
  Löschen. Footer: free slots and what "Aktualisieren" does.
- Recall dialog: "Ändert … Alles andere bleibt, wie es ist.", Gruppen and
  Einzelwerte from → to (new `parameter_texts.dart`, at most 6 then
  "+ n weitere"), offline amps skipped, complete transfer where the slot
  does not match, signal note; cancel left, 2 s hold right.
- Level 3: red hold with the consequence sentence when the scene raises a
  limiter, switches one off or switches a high-pass off
  (`SceneController.dangers`, same rule as the .sd import).
- Result bar: "„X“ abgerufen und geprüft in n Amps · Demo Amp 4 offline,
  übersprungen" with "Zurück zum vorherigen Stand".

#### Changed
- Intro states what a scene holds and that scenes do not change the FIR;
  "speichern" instead of "sichern" (glossary).
- Card headers (`PageCard`): the right-hand controls wrap onto a second
  line instead of running off the card (group page at the 1024 × 700
  minimum window).

### R10b: live page (design v4)

Design v4 step R10, part b (DECISIONS 7; mockups mac_51, mac_51b, ipad_41).

#### Added
- Scene line on top of the live page: active scene with "aktiv seit hh:mm ·
  keine Änderung seitdem / n Änderungen seitdem", the amps in one phrase
  ("Demo Amp 4 offline · 3 von 4 Amps ok") and "Szene wechseln …".
- "Szene wechseln" dialog: every scene with "aktiv" or how it differs from
  now ("2 Gruppenpegel anders", "6 Werte in 3 Amps anders"), how the amps
  get it (memory slots, complete transfer, offline amps skipped), cancel
  left and a 2 s hold naming the scene; Esc cancels.
- The show remembers the active scene and since when (optional
  `activeScene` in the show file); set by store, update and recall,
  cleared when the scene is deleted, restored by "Zurück zum vorherigen
  Stand".
- `SceneController.differenceOf`: scene vs now split into group values and
  other values in the amps (values a changed group explains count once).
- Strips: one thin dBFS meter per channel (max 4, muted channel at zero)
  with a 0 … −48 dBFS scale, "GR −1,7 dB" bar while a limiter acts, state
  line ("4 Kanäle", "1 von 2 stumm", "Limiter greift · Sub L"), M with the
  partial state, header "6 Gruppen · 13 Kanäle · am Amp bestätigt hh:mm".
- Live inspector: Gruppenpegel ("relativ · Abstände der Kanäle bleiben"),
  Kanäle with level, limiter and their own M, Gruppen-EQ bands ("Band 7 und
  8", no "reserviert"), "Gruppe öffnen".

#### Changed
- Group fader linear −60 … +12 dB with a "Pegel dB" scale; dragging moves
  from where it starts (no jump on touch); ±0.5 dB by keyboard/VoiceOver.
- Channels without a group: one line at the bottom with "Anzeigen".
- The scene buttons at the bottom and the old status strip are gone (scene
  line instead).

### Window size (macOS, Windows)

#### Changed
- The app window opens at 1280 × 800 (macOS was 800 × 600, Windows
  1280 × 720) and can't be made smaller than 1024 × 700, the smallest size
  the desktop pages are laid out for. At 800 × 600 the matrix, group and
  discovery pages ran off the window, which also failed the macOS UI tests
  whenever the runner did not keep a larger window.
- UI flows: `AppHarness.reveal` scrolls a row into the build area; the
  discovery flow uses it for the amp row below the discovery panel.

### R8c: output Ausgang page

Design v4 step R8, part c (DECISIONS 4g; mockups mac_47, mac_47b, ipad_37).

#### Added
- Ausgang page: header "Low-Z · 8 Ω · Aktiv"; Ausgangsmodus as segments
  with one explaining sentence (70/100 V codes derived, violet ?);
  Nennimpedanz with "wird im Limiter-Rechner vorgeschlagen"; "Last
  gemessen ≈ x Ω" from voltage and current (green when it fits the nominal
  impedance, orange below half or above four times); "Zustand" from the
  amp's channel status.
- Bridge pair card (read-only, meaning derived) with the bridge cable
  warning and the bridged voltage note, moved here from the limiter.
- Offline work on the output pages (design v4 11): the limiter shows "the
  questions come when sending in the comparison" instead of the live gain
  reduction and asks nothing; the Ausgang page changes the mode without the
  question and shows "nicht verbunden" for load and status; changed values
  on limiter, Ausgang and gate pages are marked "vorbereitet, noch nicht
  gesendet". The comparison now also asks before sending a changed output
  mode (danger level 3).

#### Changed
- Changing the output mode in either direction is a red 2 s hold that
  lists what else changes (gain, high-pass to 100 Hz on 1.19 for 70 V,
  limiter stays in volts, sound drop on 1.18); typing the mode is gone.

#### Removed
- Old output panel, duplicate polarity display (the channel bar has it).

### R8b: output Limiter page with speaker limit and calculator

Design v4 step R8, part b (DECISIONS 4f; mockups mac_46, mac_46b, mac_46c,
ipad_36).

#### Added
- Limiter page: header "RMS x Vrms · Peak y Vp", reduction meter with a
  0 … −24 dB scale and "greift ein", RMS and Peak cards with on/off,
  threshold field + slider (scale up to the amp maximum), "≈ W an Ω",
  "= Vrms × 1,41", Release "= ms", Auto, Halten/Abfall with violet ?.
- Loudspeaker limit per output (`ShowAmp.speakerLimits`, show file key
  `speakerLimits`; speaker presets carry an optional `speakerLimit`):
  white mark on the sliders, red zone above it, the slider stops at the
  mark; raising a threshold above it is a red 2 s hold with the
  consequence in watts and percent.
- Calculator "Aus Lautsprecher-Daten berechnen": power, rating
  (continuous / program ÷ 2 / peak ÷ 4), impedance 2/4/8/16 Ω;
  Vrms = √(P · R), Vp = Vrms × 1.41; "Übernehmen" sets both thresholds
  (capped at the amp maximum) and the speaker limit.
- Deviating limiter values show "Amp hält …, gesendet …" + "Erneut senden".

#### Changed
- Turning a limiter off is a red 2 s hold; turning on stays instant.
- Amp maximum note without gain class, marked as not yet checked on an amp.

#### Removed
- Old limiter panel and the "Wertebereiche" placeholder note.

### R8a: output FIR page and Dyn. EQ only when on

Design v4 step R8, part a (DECISIONS 4d, 4e; mockups mac_44, mac_44b,
mac_44c, mac_45, ipad_34, ipad_35).

#### Added
- FIR page: page header "FIR  name · an" with Frequenzgang / Phase /
  Laufzeit; a card with the on/off switch, name, "512 Taps · 10,7 ms lang ·
  im Amp gespeichert", the read-back status and "Datei laden …",
  "Entfernen", "…" (Zurücklesen, Vorherigen laden). Curve computed from the
  taps with the whole channel faint behind it.
- Notes on where the FIR lives: scenes in the amp do not change it; whether
  this show file takes the amp's FIR along is said per amp.
- Switching an active FIR off or removing it is a level 3 question (2 s
  hold in red, one sentence on the consequence); switching on is instant.
- Load dialog: file curve with axes, "Größte Anhebung" with frequency;
  more than +6 dB is shown orange with a sentence and loads only with a
  2 s hold (Marvin, 2026-12-14). "Name im Amp" with "höchstens 32 Zeichen".
- Dyn. EQ: the block shows only when the amp reports it on (or with
  "Ungeprüfte Funktionen anzeigen"), in the warning colour "an ·
  ungeprüft". Its page: switch, warning with "Ausschalten" (instant, one
  undo step), what was read from the amp (bands, crossover frequencies,
  curve meaning unknown). New problem `CH_DEQ_ACTIVE` lists it under
  Probleme. Raw editor only with the setting.
- Shared `DangerDialog` (level 3) and `PageSwitch`.

#### Changed
- Demo amps start with the Dyn. EQ in the factory state (off).

### R7b: output Weiche and PEQ pages

Design v4 step R7, part b (DECISIONS 4b, 4c; mockups mac_42, mac_42b,
mac_42d, mac_42e, mac_43, ipad_32, ipad_33).

#### Added
- Output Weiche and PEQ are pages of their own (like the inputs) with the
  views Frequenzgang / Phase / Laufzeit.
- Whole path: phase, group delay, compare and sum are computed from the
  feeding input (its Weiche, PEQ and bypass) through the matrix level to the
  output (Weiche, PEQ, FIR, delay, polarity). With several inputs mixed in,
  the loudest route is used and named under the graph. The Frequenzgang
  view keeps the draggable curve output-only and draws the whole path
  faintly behind it.
- "Vergleichen mit" row on both pages: any output of any amp, "Summe
  zeigen" (response view only) with a one-line explanation. Phase and
  Laufzeit mark the crossover between the two outputs with the phase or
  time difference there.
- PEQ table column "Gehört zu" with the group chip; group banner in the
  compare row; the group question names the channel that leaves the group
  EQ.
- Weiche of a locked speaker preset: lock glyph on both filters, a note
  pointing to "Entsperren", "Filter überbrücken" disabled.
- iPad: output Weiche as one row per filter with menus for characteristic
  and slope.

#### Changed
- The compare chip shows the compared output ("Kein Vergleich" when none).

#### Removed
- The shared output EQ editor (`EqEditorMode.combined`).

### R11c: offline state

Design v4 step R11, part c (DECISIONS 11; mockups mac_55, mac_55b,
ipad_45).

#### Added
- "n Änderungen vorbereitet" in the amp header of the overview: values
  changed since offline work began, counted against the state at that
  moment (kept with the show in the library until it is connected).
- Amp pages offline: "Nur in der Show · n Änderungen auf dieser Seite,
  noch nicht gesendet" (only the values of that page) instead of a plain
  "Nur in der Show"; the channel bar's live area says "nicht verbunden".

#### Changed
- Offline the overview shows no live values (meters, GR, Vp, load, °C,
  status) and no PSU temperature: the stand-ins have none.
- A long confirmation line in the page header ellipsizes instead of
  squeezing the channel selector.

### R11d: "Show und Amps unterscheiden sich"

Design v4 step R11, part d (DECISIONS 12; mockups mac_56, mac_56b,
mac_56c, ipad_46).

#### Added
- One dialog when connecting after offline work: a card per amp of the
  show with the choice "An Amp senden" / "Vom Amp übernehmen" and the
  differing values in user words (In der Show → Im Amp, first 3 + "Alle n
  Unterschiede zeigen"). It opens by itself once; "Später" sends nothing
  and leaves the bar "n Amps haben andere Werte als die Show. Es wurde
  nichts gesendet." with "Ansehen …".
- One button applies every choice: a 2 s hold naming the result ("2 s
  halten: Übernehmen (1 senden · 1 vom Amp)"), red with a consequence
  sentence when sending raises a limiter, switches a limiter or the
  high-pass off or bypasses the filters; a normal button when the show
  only takes the amps' state (no sound change).
- Sending is the verified import including FIR filters (gap A2); FIRs that
  differ from the ones read from the amp are listed per output, and an
  amp only counts as matching when its FIRs match too.
- "Anderen Amp zuordnen …" (gap A1) when another device answers at the
  amp's IP: pick the replacement at the same IP or another connected amp
  of the same platform; it is compared, nothing is sent.
- Result view per amp: "gesendet und am Amp geprüft · n Werte" (with
  "Peak-Limiter nicht geprüft" where firmware 1.18 cannot read it back),
  "Show hat den Stand des Amps übernommen", "passte schon", "nicht
  zugeordnet · Show behält ihren Stand" with "Zuordnen …".

#### Changed
- The old per-amp send/take buttons with separate confirmations and "An
  alle senden" are gone.

### R11a: problem list, problem details and log

Design v4 step R11, part a (DECISIONS 9; mockups mac_53, mac_53b-e,
ipad_43, ipad_43b, ipad_43c).

#### Added
- Problem list in three sections: JETZT (warnings and errors, counted),
  KURZ AUFGETRETEN (amp and channel problems that came and went while
  nobody looked at the list; they stay until "Gesehen") and HINWEISE
  ("nicht mitgezählt"). Empty: "Keine Probleme" with the last solved
  problems ("Zuletzt gelöst"). Inline actions only where safe: "Erneut
  verbinden" (offline amp) and "Erneut versuchen" (mute all that did not
  reach every amp). The counter shows "n kurz aufgetreten" when nothing
  counts right now but something came and went unseen.
- Open load: a channel that drove a load in this session and then reports
  open load is a warning "Last verloren" (`CH_LOAD_LOST`); a spare output
  stays a hint (derived; open-load detection to be confirmed on an amp).
- Problem details: amp, channel ("Ausgang 2 „Delay L“"), block and "seit
  14:03 (vor 4 Min.)"; useful values in a box (last load, channel
  temperature with violet ?); code, IP, firmware and technical text folded
  under "Für den Support". "Diagnosedatei speichern …" on the side,
  "Schließen" and one action ("Zum Kanal", "Erneut verbinden" …) on the
  main side (Windows reversed).
- "Wert weicht ab": Gesendet / Amp meldet (orange) / Versuche, "Amp-Wert
  übernehmen" and "Erneut senden". Sending again is a red 2 s hold with a
  consequence sentence when it would raise a limiter, switch a limiter or
  the high-pass off, or bypass the filters.
- Log as a table above the status bar: Zeit · glyph · Amp · Ereignis,
  newest first, "Alle / Nur Probleme", amp filter, "Diagnosedatei speichern
  …", "Ansicht leeren" (the log on disk stays). iPad: a sheet with
  "Fertig". ⇧⌘L (Ctrl+Shift+L) opens and closes it.
- Channel problems are logged when they start and when they end
  ("Sub L · Übertemperatur", "Sub L · Übertemperatur beendet").

#### Changed
- Log and status bar speak the user's language: "Top L · Pegel −3,0 dB am
  Amp bestätigt", "Top L · Limiter: Wert weicht ab (gesendet 40,0 Vp, Amp
  36,0 Vp)" instead of developer text such as "Bestätigt:
  out1.noiseGate=true". Events carry channel, block and value
  (`LogSubject`); the technical text stays for the diagnostic file only.
- Texts: "Wert weicht ab" cause and next step and "Kanalschutz aktiv"
  cause and next step as in the mockups; "Diagnosedatei speichern …".

### R10a: group page (design v4)

Design v4 step R10, part a (DECISIONS 6; mockups mac_50, mac_50b, ipad_40).

#### Added
- Group header in the top bar: name, "Gruppe · n Kanäle in n Amps · am Amp
  bestätigt hh:mm" and a "…" menu (Umbenennen, Kanäle hinzufügen, Gruppe
  löschen); a double click on the name renames.
- Kanäle table: Kanal, Amp · Ausgang (iPad: second line), signal meter with
  dBFS, Zustand (write problem with Wiederholen, else "Limiter greift ein"
  or the channel state), Pegel, M per channel, Gruppen-EQ ("Bänder 7, 8",
  "herausgenommen · Wieder aufnehmen", bands in use) and a row "…" (Kanal
  öffnen, aus Gruppen-EQ herausnehmen, aus Gruppe entfernen).
- Deleting a group and removing a channel from a group can be undone (show
  only, nothing is sent to an amp; new show-only undo step).
- Goldens for iPad landscape, the delete question and a band in use.

#### Changed
- Gruppenpegel: one row with value, −1 / +1, a linear slider −60 … +12 dB
  with scale, and M with a partial state (half red when some members are
  muted).
- Gruppen-EQ: "nutzt Band 7 und 8 jedes Kanals" + "Bänder ändern …" (1 to
  4 bands, the band count follows) instead of the band count segments;
  one row per band with boxed fields, the curve with dB/Hz axes, one note.
- Delete question names the channels and says it can be undone (blue
  button, no hold: data only, DECISIONS 14).
- No inspector on the group page (DECISIONS: inspector only on the
  overview and the live page).

### R7a: output Gate page and slim speaker preset bar

Design v4 step R7, part a (DECISIONS 4a, 4b preset bar; mockups mac_41,
mac_41b, mac_42d, ipad_31).

#### Added
- Gate page of an output: page header with the read-back summary, a card
  with the on/off switch and one sentence on what the gate does. Firmware
  1.19: threshold field and slider −100 … 0 dB with a labelled scale
  (greyed while the gate is off). Firmware 1.18: "fest im Amp, etwa
  −84 dBFS · bei diesem Amp nicht einstellbar". Notes: times fixed in the
  amp; the threshold is not yet checked on an amp and the amp does not
  report whether the gate is open (violet ?).
- Sub hint: an output with an active low-pass below 200 Hz and the gate on
  shows a warning with "Gate ausschalten" (safer direction: instant, one
  undo step).
- `ScaleSlider` (linear slider with labelled scale) and block page parts
  (`BlockPageHeader`, `PageCard`, `PageNote`, `WarnMessage`, `PageColumns`)
  for the output pages that follow.

#### Changed
- Speaker preset bar: one slim row under the chain on every output page
  (was a card above the channel bar). Locked: name, lock, "stimmt mit dem
  Amp überein" and only "Entsperren"; unlocked: load, save, lock, detach.
- Chain block names "Gate" (was "Noise Gate") and "Weiche" (was "HP / LP"),
  the same wording as R3.

#### Removed
- `NoiseGatePanel` (replaced by the Gate page) and the placeholder note
  "Wertebereiche sind Platzhalter" on the gate (replaced by the violet ?).

### R3: design v4 texts and glossary

Third step of the design v4 implementation: every user text (German and
English) follows the agreed glossary and page decisions (DECISIONS.md,
global rules, sections 2-17, polish list). Layouts stay; new page
structure follows from R4 on.

#### Changed
- Glossary: "Speichern / Gespeichert" (never "Sichern"), "Speicherplätze im
  Amp" (never "Szenen im Amp" or "Szenenplatz"), "Bereit" for status code 8
  (was "Leerlauf"), "Keine Last", "Vp" (was "Vpk"), "Weiche" as block name
  (was "HP / LP"), "Gate" (was "Noise Gate"), "Filter überbrücken" (was
  "Bypass" / "EQ überbrückt"), FIR and limiter "an / aus" (was "aktiv /
  umgangen"), "Laufzeit" (was "Gruppenlaufzeit"), "Nennimpedanz" (was
  "Last"), "Quellenabgleich" and "Umschalten bei Signalausfall", "Standort"
  (was "Ort"), "Leistung und Brücke", "Speicherplätze und Dateien im Amp"
  (was "Werkzeuge"), "Protokoll" (was "Ereignisprotokoll").
- Problem texts: "Wert weicht ab", "Erneut senden", "Amp-Wert übernehmen",
  "Gesendet" vs "Amp meldet", "Keine Last erkannt", "Protokoll öffnen";
  help texts say "wähle „Erneut versuchen“" instead of "tippe"; the port
  number moved out of the cause text (it stays in the support facts).
- Offline or silent amps offer "Erneut verbinden" everywhere (was
  "Erneut versuchen"); network problems keep "Erneut versuchen".
- Show sync: "Show und Amps unterscheiden sich" / "Wähle pro Amp, welcher
  Stand gilt"; .sd conversion choice "An diesen Amp anpassen (empfohlen)" /
  "Werte 1:1 aus der Datei übernehmen" (was "wörtlich").
- No developer words in user texts: "Plattform" became "Firmware 1.18 /
  1.19" (also in the .sd import dialog, without byte sizes), "Telemetrie"
  became "Live-Werte", "vollständiger geprüfter Import (Workaround)"
  became "komplette Übertragung" plus the audible effect ("der Ton kann
  etwa 1 Sekunde aussetzen"), "Emulator", "Platzhalter", "unbestätigt",
  "auf Hardware nicht bestätigt" became "noch nicht am Amp geprüft".
- "bestätigt" now only means a value the amp confirmed; unchecked
  functions say "noch nicht am Amp geprüft" (setting "Ungeprüfte
  Funktionen anzeigen").
- The amp header in the overview shows IP and PSU temperature only (gain
  class "G39", channel layout and scene removed); the channel page subtitle
  and the limiter maximum note no longer show the gain class.
- The FIR switch reads "an / aus" (on = FIR active), no longer "on =
  bypassed".
- Standby note: "Die Lüfter laufen weiter."
- English texts mirror the German ones and write "amp" in lowercase in
  running text.

#### Added
- Glossary test (`test/ui/widgets/glossary_test.dart`): fails when an old or
  internal word comes back into the German or English texts.

### R6b: input Quelle, Weiche and PEQ pages, "Filter überbrücken"

Design v4 step R6, part b (DECISIONS 3a–3c, mockups mac_30–32c, ipad_18–20).

#### Added
- Quelle page of an input as cards: connection Analog / Dante / AES /
  Automatic (connections the amp does not offer are greyed), analog jack
  (In 1–4), "Umschalten bei Signalausfall" (1st / 2nd source, backup,
  threshold, flow line; active only with Automatic) and source matching
  (level and delay per source). Unverified meanings carry the violet ?.
- Older platform: source settings are collected (`PendingImports`) and sent
  together with "An Amp senden" as one verified import, or dropped with
  "Verwerfen"; the bar says that sending can interrupt the sound for about a
  second. Values waiting to be sent carry a blue dot. The newer platform
  applies each change at once (single commands).
- Input Weiche page: crossover curve −30 … +6 dB with HP/LP handles and the
  whole channel as a faint context curve; cards for high-pass and low-pass
  with on/off, frequency, characteristic and slope (Bessel and
  Linkwitz-Riley only at 12/24/48 dB/oct; changing the characteristic keeps
  the closest slope).
- Input PEQ page: PEQ total with the crossover dashed as context, all eight
  bands in an editable table on desktop (band buttons + editor on iPad),
  "…" menu (copy, paste, reset zoom). No phase view on inputs.
- "Filter überbrücken" (channel bypass) on the Weiche and PEQ pages: orange
  when on, banner with "Wieder einschalten", chain blocks say "überbrückt".
  With an active high-pass where it matters (an output, or an input that
  feeds outputs) it asks first: red 2 s hold naming the high-pass and the
  outputs. Switching a high-pass off asks the same way; switching back on is
  always instant. The output editor uses the same questions.
- `ChoiceSegments` (segmented choice with greyed options), EQ graph options
  for a subset of handles, its own main curve, a context curve and an
  asymmetric dB axis; `EqWorkbench.partial` (response of some slots only).
- Demo: the first amp's mix inputs have a 25 Hz high-pass and two bands.

#### Changed
- Source code 3 is shown as "Automatisch" / "Automatic".
- Texts: "1. Quelle", "2. Quelle", "Reserve", "Quellenabgleich"; the flow
  line shows only the chain.

#### Fixed
- "Mute all" restore: a health change of an amp while the restore was still
  on its way counted as the amp coming back and muted it again (seen as an
  intermittent Mac UI test failure on main). No amp joins "mute all" while
  the restore or "unmute all" is being sent.

#### Removed
- The routing page's import workaround paragraph (developer wording).

### R6a: amp page frame, matrix junction and central matrix page

First part of R6 (DECISIONS 3a, 3d; mockups mac_30, mac_34, mac_35,
ipad_18, ipad_22).

#### Added
- Channel bar on every amp page instead of the inspector: Eingangspegel /
  Ausgangspegel as field + fader (−80..+12 dB with fader taper and a
  labelled dB scale) + M, delay in ms and in m (typing metres writes ms).
  Outputs add polarity and the live values Vp, A, °C (violet ?) and GR.
  Inputs add the input meter: the level the amp reports for the input
  (20·log10, dBFS scale −48..0) with a clip box from the 1.19 input clip
  flag; both marked "noch nicht am Amp geprüft".
- Central matrix page per amp (one editable 4×4 grid, inputs as columns,
  outputs as rows): opened with the new "Matrix" button in the "Ganzer
  Amp" group or from the chain. Off cells say "aus" and keep their level.
  A click selects a cell; double click (or long press) switches the
  route. The detail panel shows Weg an/aus (violet ?), Pegel as field +
  fader with scale, "Gesamt bis Ausgang" (input level + matrix level +
  output level, computed by the app) and links to both channels. The
  channel it was opened from is marked.
- Matrix junction block: last block of an input chain ("→ Sub L, Sub R"),
  first block of an output chain ("← Mix L, Mix R"). Its menu opens the
  matrix page or goes straight on to the outputs / back to the inputs,
  each with its matrix level.

#### Changed
- Channel selector: labelled groups "Eingänge", "Ausgänge", "Ganzer Amp"
  (Matrix, Amp) with the channel names in the segments.
- The chain is one flat strip joined by chevrons (arrows into and out of
  the matrix); blocks have one summary line.
- Outputs open on their first processing block (Gate) instead of the
  matrix; the output "Eingang" block (routing of the feeding input) is
  gone, the matrix junction replaces it.
- No inspector and no inspector button on amp pages (the overview keeps
  it). Header subtitle "Eingang 2 · 192.0.2.11".

#### Removed
- Matrix cell dialog with ±1 dB steps (the detail panel replaces it).

### R5c: overview inspector

Last part of R5 (DECISIONS 2, mockups mac_01, mac_01b, ipad_01b).

#### Changed
- The inspector is built from flat sections divided by hairlines instead of
  cards: level, live values, frequency response, signal flow.
- The level fader runs from −80 to +12 dB. It has a mixer-style taper (fine
  near 0 dB) and a labelled scale under it (−80 dB, −20, −10, 0, +12).
  Before it was linear, with no scale.
- The delay can also be typed in metres (343 m/s). Before, the metres value
  was text only.
- Live values are one row each with full names and units: Spannung Vpk,
  Strom A, Last (geschätzt) Ω, Temperatur °C, Pegelreduktion dB.
- The small frequency response has a grid with labelled dB and Hz axes. A
  note under it says what it includes: crossover, EQ and FIR on outputs,
  crossover and EQ on inputs.
- The signal flow list lost its round markers, which looked like radio
  buttons. The open block is still highlighted.
- With no channel selected, the overview's inspector says "Kein Kanal
  gewählt" and explains what clicking a channel in the table shows.
- iPad: the overview table keeps the full width and has no inspector
  button. Tapping a channel slides the inspector in from the right.
  "Fertig" (44 pt) closes it and clears the selection.

### R5b: overview table

Second part of R5 (DECISIONS 2, mockups mac_01, 01d, 01f, 01g, 01h).

#### Changed
- The overview is one table instead of a card per amp. The header row
  stays put while scrolling and names every unit: Kanal, signal meter
  in dBFS with a scale (−24 / −12 / 0) and a clip box, GR dB, Vp,
  Last Ω, °C, Status, Pegel dB, Gruppe, M. Narrower windows and the iPad
  leave out columns (°C, Last Ω, GR, Vp, Gruppe, Status, in that order)
  but always keep the header. Before, the header scrolled away, had no
  units, and was missing completely below 660 px.
- The amp row shows only name, location (when set), IP and
  "Netzteil 41 °C". Gain class, inputs/outputs and scene are gone.
  Between two amps there is a 10 px darker gap.
- Offline amp: one row with "offline seit 14:00 · IP · 4 Kanäle in der
  Show" and "Erneut verbinden". Connecting: "wird verbunden · Zustand
  wird gelesen, es wird nichts gesendet".
- The amp's "…" menu holds Amp-Seite öffnen, Umbenennen …, Standort
  ändern …, Blinken lassen (firmware 1.19), Standby …, and Aus der Show
  entfernen … (asks first, red button). The open-channel and remove
  icons are gone from the row.
- Standby asks with a 2 s hold in both directions and names the outputs
  that carry signal. Return never triggers it.
- "Auswählen" sits next to the page title. The selection bar runs across
  the table above its header.
- The demo scenario moved from under every amp into the amp's "…" menu
  as "Demo-Szenario" (Marvin's decision).
- "Amps im Netzwerk suchen …" and "Per IP-Adresse hinzufügen …" sit at
  the end of the table (live mode).

#### Added
- Signal level in dBFS (`ChannelTelemetry.signalDbfs`). Older firmware:
  20·log10(level / 1.8), with the scaling proven in the emulator. Newer
  firmware: 20·log10(level), as another controller program shows it.
  The tap point is not confirmed for either, so the header shows the
  violet "?".
- Last Ω column: an estimate from V/A. "offen" shows red only when the
  channel had a load before and lost it; a spare channel stays grey
  (DECISIONS 9).

### R5a: start screen and empty overview

First part of R5 (DECISIONS 1 and 2, mockups mac_09*, ipad_07*, mac_01e).

#### Added
- Start screen as agreed: "Neue Show …" and "Show-Datei öffnen …", then
  "Zuletzt geöffnet" as a table (Show, Gespeichert, Amps, Gruppen,
  Szenen), the demo show below, and Einstellungen, version and "Über die
  App" at the bottom left. Desktop: a click selects, a double click or
  Enter opens, arrow keys move. iPad: a tap opens.
- "Neue Show" dialog: the name (prefilled with today's date) and the
  groups to create (Keine, Top/Sub, Monitor). The templates moved here
  from the start screen.
- Row menu per show: Öffnen, Umbenennen …, Duplizieren, Im Finder /
  Explorer / Dateien zeigen, Löschen … (red button, no hold: only the
  file is affected).
- Missing show file: the row says "Datei fehlt" with "Suchen …"; the
  picked file is linked to the show again.
- Drag and drop of show files onto the window (macOS and Windows, native
  code; no new package).
- Empty overview of a new show: "Noch keine Amps" with "Netzwerk
  durchsuchen", "Per IP-Adresse hinzufügen …" and the demo link; no
  inspector and no next-step bar beside it.
- Goldens: start screen with a missing file, the "Neue Show" dialog, the
  row menu, the first start without shows, the empty overview; start
  screen and empty overview also on iPad landscape.

#### Changed
- Show files are named after the show ("Stadtfest 2027.dspshow"), renamed
  with it, and numbered when the name is taken. Older files named by id
  keep working and are renamed on the next save. On iPad the files live
  in the app's Documents folder, so they show in the Files app.
- "Amps suchen" moved from the start screen to the overview.
- iPad: buttons on the start screen, in its dialogs and in the empty
  overview are 44 pt high.
- The start table leaves out the count columns in a narrow window.

#### Fixed
- "Show-Datei öffnen …" did nothing in the real app (it used the in-memory
  file source of the tests).

### R4b: mute all and operating levels

Second part of R4 (DECISIONS 10, 17): mute all with its memory and the
three operating levels.

#### Added
- "Alle stummschalten": hold 1 s in the top bar, or Shift+Cmd+M (Windows
  Ctrl+Shift+M) for a hold dialog. A hint explains it before the hold.
- Red bar while all is muted: "Alle Ausgänge stumm · seit 14:00 · 3 von 3
  erreichbaren Amps bestätigt · Demo Amp 4 offline", with "2 s halten:
  Wiederherstellen" (preview of what gets loud) or, when the state from
  before is not known, "2 s halten: Alle wieder laut". Not all amps
  confirmed: the bar names them and offers "Erneut versuchen".
- The state from before is saved with the show at once (`muteAll` in the
  show file). After reopening the show the bar is back, and an amp that
  comes back while all is muted is muted at once (logged).
- Operating levels Bearbeiten / Betrieb (Cmd+L) / Gesperrt (Option+Cmd+L;
  Windows Ctrl+L / Ctrl+Alt+L) from the lock menu. Betrieb allows only
  level, mute and scene recall; Gesperrt nothing but navigation and mute
  all. Back to Bearbeiten with a 2 s hold in the bar. Scrolling keeps
  working; a press on a locked control says why nothing happens, and the
  keyboard reaches only the allowed controls.

#### Changed
- Restoring needs Bearbeiten or Betrieb; muting all works on every level.
- Restoring clears the memory; amps offline at that moment stay muted
  and get nothing sent later without asking.

### R4a: design v4 app frame

Third step of the design v4 implementation (part 1 of R4, DECISIONS 2, 11,
global save model): the frame around every page. Mute all, restore and
the three-level operating lock follow in R4b.

#### Changed
- Top bar: title and subtitle left; undo, redo, problem counter, mute all,
  lock, inspector and menu right. The amps summary and the connection
  pill left the top bar.
- Problem counter says "1 Problem" / "Keine Probleme" with its glyph; on
  iPad it is a framed 44 pt button with glyph and number.
- Sidebar: show name with save state ("Gespeichert 14:02") and a DEMO or
  OFFLINE label instead of the yellow or grey window frame and the demo
  banner. No app name and "Show" heading. Amps carry a status glyph
  (dot, error circle, grey ring) and no IP address. Groups show their
  channel count; the "Gruppen" heading opens the list of all groups.
- One status bar at the bottom over screen and inspector: "Protokoll",
  the latest entry (time, glyph, text) and the amps summary on the right
  ("4 Amps · 3 synchron"; offline "4 Amps in der Show · nicht verbunden").
- Offline bar: "Offline · Es wird nichts gesendet. Änderungen gehen nur in
  die Show. Die Amps spielen weiter wie bisher." with "Mit Amps verbinden …";
  the status bar says "Offline-Modus: nichts wird gesendet".
- Show and amps differ: "n Amps haben andere Werte als die Show. Es wurde
  nichts gesendet." with "Ansehen …" (DECISIONS 12 wording).
- Bars under the top bar span the screen and the inspector.
- Overview subtitle "4 Amps · 16 Kanäle"; amp page subtitle without the
  gain class.

#### Added
- Confirmation line on the amp page (save model "live + sichtbare
  Bestätigung"): "Am Amp bestätigt · 14:03", "Wird gesendet …", "Werte
  weichen vom Amp ab" or, offline, "Nur in der Show". The time is the last
  verified write or the read that brought the amp in sync.
- Touch layout switch (`TouchLayout`): iPad gets 44 pt targets; the iPad
  goldens use it.

#### Removed
- Demo and offline window frames, the demo banner, the connection pill,
  the "Alle Gruppen" sidebar row and the group offset in the sidebar
  (it stays on the groups page and the live page).

### CI: public repository

#### Changed
- The repository is public, so GitHub-hosted runners are free: the
  Windows build now also runs for every pull request. The macOS/iOS builds
  and UI tests stay on the self-hosted Mac runners and never run for pull
  requests (a self-hosted runner must not run pull request code).

### R2: design v4 building blocks

Second step of the design v4 implementation: the shared building blocks
of design system sheets ds1/ds2 and the dialog patterns (DECISIONS 14).
Page layouts stay; the pages get rebuilt from R4 on.

#### Changed
- Panels are flat: one surface, hairline border, no gradient, light edge
  or shadow. Status dots have no glow.
- Status system with eight levels, each glyph + colour + text (`StatusLevel`,
  `StatusText`): ok = small green dot, hint = info glyph without hue,
  sending = three dots, warning = orange triangle, error = red filled
  circle, muted = red, offline = grey ring, not yet verified = violet "?"
  (was a flask). Status words stay text2; only errors are red. Problem
  hints use the info glyph (was a light bulb).
- Top bar status is glyph + text instead of coloured capsules.
- Hold button with guard levels (`HoldLevel.confirm` blue, `danger` red):
  the text variant is a control button that fills from left to right while
  held. Enter never triggers a hold (test).
- Dialogs (all 36) use `AppDialog`: Mac and iPad keep cancel left and the
  action right, Windows reverses the order; Abbrechen is a neutral control
  button; dialog title 15 pt semibold.
- Buttons: filled accent for the main action, neutral control buttons,
  text links in the accent, accent outline on keyboard focus, 32 pt high.
  Switches and checkboxes use the accent when on; sliders a neutral fill
  with a white knob.
- Signal chain blocks: symbol before the title (DECISIONS 3d), flat, the
  selected block in the neutral selection colour.
- Meters: flat fill, green up to the indicator threshold, orange above,
  red on clip; track in the well colour.
- EQ, phase and mini curves: one accent line without glow or fill, graph
  background in the well colour, axis units at the axis end ("dB", "Hz",
  "ms").
- New tests for the status glyphs, dialog order and hold button; goldens
  regenerated.

### R1: design v4 colours and type

First step of the design v4 implementation (plan R1–R13): design tokens
only, no layout changes.

#### Changed
- Colours: neutral greys without a blue cast (dark canvas #1C1C1E, sidebar
  #232325; light canvas #F6F6F7), one steel-blue accent #5A93E0 (dark) /
  #2E6BC6 (light) for selection, focus, switches on and the main curve.
  Status colours ok/warn/error/unverified of the v4 design system; new
  `mute` colour for the filled M (the only red area in normal operation).
- No card gradients, light edges or card shadows any more (token values;
  the flat panel widgets follow in R2).
- Groups and hints carry no hue of their own any more (text2).
- New layer tokens `bgToolbar`, `bgControl`, `bgSelected`, `bgWell`; input
  fields sit on `bgWell`, segments and M buttons on `bgControl`, selected
  segments and navigation on `bgSelected` (neutral).
- Type: large values 24 pt medium, screen titles 14 pt, section labels in
  normal case (no upper case, no letter spacing).
- Radii 5 / 6 / 8 / 10 pt; desktop table row token 28 pt.
- Contrast: every text level reaches 4.5:1 on every layer text sits on.
  text3 is #949499 (dark) / #6A6A70 (light), because the sheet values miss
  4.5:1 on the toolbar and dialog (dark) and sidebar (light) layers. Text
  on the dark-mode accent is dark (white reaches only 3.1:1).
- Goldens regenerated.

### Cleanup 4: documentation, app name, emulator trigger

Last cleanup PR from the December 2026 audit (items D1–D7).

#### Changed
- The app is called "Open DSP Controller" in the macOS menu bar and Dock,
  on the iPad home screen and in the Windows title bar and file details
  (was `open_dsp_controller`). Bundle ID, binary and file names stay.
- README: status table brought up to date (M11, U4–U8, tools, F1, P2,
  E2E part 1); the document table lists `doc/app-e2e-test.md`.
- UI spec: status of the delivery plan; section 14.1 lists only the
  settings that exist and names the ones not built yet.
- UI testing rules numbered without a gap.
- Emulator workflow also runs after pushes to `main` that change
  `lib/app/`, because the app end-to-end test drives the app logic
  against the emulators (self-hosted runner, no Actions minutes).

### Cleanup 3: one glossary for the German texts

Third cleanup PR from the December 2026 audit: the German texts use the
agreed terms (design review, December 2026).

#### Changed
- "Amp" everywhere instead of "Verstärker" (about 170 texts) and instead
  of "Gerät" where the amp is meant (`Am Amp geändert`, `Amp-Seite`,
  `Amp-Daten`); "Gerät" stays only for other devices on the network.
- "Speicherplatz" instead of "Platz" and "Slot" for the amp's scene memory.
- "Pegel" instead of "Vol" (overview column) and "Lautstärke" (screen
  reader label).
- "Alle stumm" instead of "Alles stumm" on the button, as in the rest of
  the app.
- English: "Amp" instead of "Device" for the Amp page segment and its
  texts (`Amp info`, `Amp slots …`).
- Goldens updated for the new words.

### Cleanup 2: dead code and leftovers

Second cleanup PR from the December 2026 audit (items B1–B9). No visible
change in the app.

#### Removed
- `BlockReadout` (read-only block view from before the editors existed)
  with its key and text; 8 unused texts in English and German
  (`comingLater`, `noAnswerBody`, `workspaceChannels`, `evChannelWrite`,
  `eqOn`, `firResultDiffers`, `exportFailed`, `blockReadOnly`).
- Unused methods `GroupController.refOf`, `ShowSyncController.dismissResults`,
  `SpeakerPresetController.importToLibrary`, `inputMember()` and the key
  `AppKeys.loadEstimate`.
- Dependency `cupertino_icons` (never used; removed from NOTICE).
- The re-export files `test/support/sim_network.dart` and
  `simulated_amp.dart` from U1; tests import `lib/demo/` directly.
- Flutter template comments in `pubspec.yaml` and `analysis_options.yaml`,
  Android lines and an unused fixture exception in `.gitignore`.

#### Changed
- Comments that said a function "comes later" although it exists now
  (show file dialog, show sending, amp label, v118 codec).
- More lint rules: `unawaited_futures`, `prefer_final_locals`,
  `avoid_void_async`, `unnecessary_lambdas`, `prefer_single_quotes`,
  `avoid_unused_constructor_parameters`, `cancel_subscriptions`,
  `close_sinks`, `directives_ordering`, `prefer_const_constructors`; the
  few findings are fixed (import order, two un-awaited futures).

### Cleanup 1: honest settings and texts

First of four cleanup PRs from the December 2026 audit: nothing in the UI
promises a function that is not there.

#### Removed
- Settings that did nothing: "Output level column in the overview" (never
  read) and "Keep screen awake (iPad)" (no wakelock). Both come back when
  they are built; old `settings.json` files still load.
- Greyed "follows" entries in the settings: network interface choice, UI
  lock PIN, hardware check status.

#### Changed
- Settings footer says that settings are saved (it still said "saving them
  follows", but they are kept in `settings.json` since U3a). The manual IP
  note is a plain hint instead of a row that looks tappable.
- Older platform: the rotary lock is shown as the amp reports it and no
  longer offered as a switch. Its firmware does not take the lock from an
  import and no single command is known (finding E2E-3, workaround); a
  note on the Amp page says so.
- Gain matching on an amp with erased memory: setting the level or the
  delay alone now works. The erased partner field is sent as 0 dB / 0 ms
  instead of refusing the write (finding E2E-5).
- Inspector live values: load estimate and temperature show why they are
  unconfirmed (tooltip and screen reader).

#### Fixed
- EQ: the dialog for paste or A/B on bands owned by a group showed the
  button label "Leave out of group EQ" as its explanation; it now explains
  the choice.

### Tools part C: speaker presets

Speaker presets as in the design addendum 4.4 (mockup G3): one setup per
speaker model, applied to an output with read-back check and locked there.

#### Added
- Core `SpeakerPreset` (crossover HP/LP, optional 8 PEQ bands, optional
  FIR, RMS and peak limiter) and `PresetBinding`; show file keys
  `speakerPresets` and `outputPresets` (optional, format v1 kept; see
  `doc/show-file-format.md`).
- App library `speaker_presets.json` (`SpeakerPresetController`): save an
  output as preset (PEQ off by default so it stays free for the room, FIR
  optional), apply from the library or from the open show, delete with a
  question (shows keep their copy).
- Applying sends the filter bands in one verified write (one undo step),
  the limiters through the limiter engine (RMS auto is switched off so the
  preset's attack and release count), the FIR muted during the transfer as
  set; then the output is bound and locked.
- Preset bar on every output page: preset name, lock state, "matches the
  Amp" or "n values differ from the preset" (read-back against the preset)
  with `Apply again`, `Load preset…`, `Save as preset…`, `Unlock`/`Lock`,
  `Detach`. Unlocking and locking are logged.
- Lock (app-side): locked HP/LP, PEQ, FIR and limiter blocks show a lock in
  the chain and refuse changes (EQ handles, band fields, A/B, EQ paste, FIR
  load/remove/bypass, limiter fields) with a note; channel paste skips the
  locked parts and says so.

### Tools part B: power class check and bridge display

Limiter safety from the user videos and the class findings (report 4.3);
no new device writes.

#### Added
- Core `ClassMaximum`: the limiter maxima (RMS +68, peak +81 of the
  channel block) the amp stores from its gain class (emulator-proven, not
  seen on hardware). `ParameterController.setLimiter` refuses thresholds
  above them (`LIM_ABOVE_CLASS_MAX`) before anything is sent; the
  limiter fields are capped at them. Refusals are now thrown synchronously
  so the fleet reports them as a failed write.
- `Device › Power class and bridge`: class from the Amp name, limiter
  maximum as the Amp reports it, `Rated output voltage (data sheet)` entered
  by the user (show file key `ratedVrms`, app-side only). A class that does
  not fit the rated voltage shows a warning with an estimate of the real
  limit (`80 V set ≈ 112 V real`, labelled estimate, to be measured).
- Bridge state of both output pairs as the Amp stores it (meaning
  derived), the wiring warning (bridge cable and setting must match;
  93 V set / 114 V measured in practice), and on the limiter of a bridged
  pair the computed speaker voltage (≈ 2 × channel). Every limiter panel
  reminds to check the bridge cable.

#### Fixed
- Live page: in a short window the group columns scroll instead of
  overflowing (found by the macOS UI test).

#### Not added
- Switching the bridge: the meaning of the bridge byte values is derived
  only, so the app does not write it yet (open item for the hardware
  check).

### E2E part 1: every app function against the emulators

App-level end-to-end test (no widgets; screen tests follow after the design
update). Details, coverage table and findings: `doc/app-e2e-test.md`.

#### Added
- `test/integration/e2e/`: one set of scenarios driven through the app's
  controllers (connect, every writable parameter, quick controls, mute all,
  undo, EQ, limiters, output mode, FIR, device slots, `.sd` files, channel
  copy/paste, groups, show scenes, offline work and send, device functions,
  network setup, error codes). Runs on the built-in simulated amps in every
  CI run and against the v118 + v119 emulators (one mixed show) on the Mac
  runner (new step in `emulator.yml`).

#### Fixed (app bugs the run found)
- A limiter value the core refuses (out of range, RMS auto on the older
  platform) now ends as a failed write with its problem code instead of an
  unhandled exception (E2E-2; for example a v118 limiter pasted onto a v119
  amp).
- Erased memory (NaN) no longer blocks EQ edits: erased band fields count
  as unchanged and are not sent (E2E-4).

#### Changed
- Workaround for E2E-1: both emulated firmwares keep Q = 0 in the HP/LP
  slots (0 and 9) for a single Q command. The app now keeps the stored Q in
  these slots (no Q command, no false "deviating"), and the preset
  validation accepts Q = 0 there also when the filter is on, so imports
  (names, source, output mode, `.sd`, show send) keep working after an HP
  is set. Q is not used by HP/LP (the type sets the shape); confirm on
  device.

#### Open findings
- E2E-3 (v118 rotary lock not taken by import), E2E-5 (erased
  gain matching), E2E-6 (same MAC merges two amps), E2E-7 (lock lingers
  after own import). See `doc/app-e2e-test.md`.

### Tools part A: channel copy/paste, crossover view

Working tools on the amp page (addendum 10); no new device functions.

#### Added
- `Copy channel` / `Paste` next to the channel selector: copies EQ and
  crossover (all 10 filters), level, delay, polarity, noise gate and both
  limiters of one channel. The paste dialog picks the parts (level off by
  default) and any number of target channels on every Amp of the show
  (same direction: inputs to inputs, outputs to outputs) and previews the
  changes per channel. Each Amp gets one verified write (one undo step);
  limiters go through their own engine with read-back. Mute, names and
  routing are never pasted; EQ bands a group writes on a target stay as
  they are; values a target platform lacks (gate threshold, RMS auto) are
  left out and named.
- EQ `Compare`: another output (any Amp) drawn dashed under the curve,
  level relative to this channel, and `Sum`: the computed electrical sum
  of both (EQ, crossover, FIR incl. its latency, delay, polarity, output
  level; no input EQ, matrix, speakers or room), labelled as computed.
  Core: `FrequencyResponse.sum`, `DeviceParameter.onChannel`,
  `Fleet.setChannelValues`.

#### Checked
- The setting `Mute during FIR load` was already the default of the FIR
  load, remove and restore dialogs and of `.sd` import with FIR; a test
  now proves that switching it off starts the dialog unticked and sends no
  mute commands.

### U7 part 3: Device › Tools (device scene slots, .sd files)

The amp's own scene slots and the vendor's preset files, as tools on the
amp page (spec 8.1, 8.2; addendum 4.3). Show scenes stay under Scenes.

#### Added
- `Device › Tools` section with `Device slots …`, `Export .sd …` and
  `Import .sd …`. Offline it sends nothing and says so.
- Slot list as the amp reports it (24 / 40 slots, marked unconfirmed on
  hardware): name or `empty`, `Show: <scene>` where a show scene lives.
  `Recall` (confirmed, signal note; read-back and limiter check; an empty
  slot cannot be recalled, an erased one is reported and undone),
  `Save here` (ASCII name, overwrite and show-scene notes, power warning;
  verified by the directory read-back), `Clear all scene names …` (the
  device has no single-slot delete: confirmation lists every name that
  goes and warns about show scenes).
- `.sd` export: whole state, optionally with the 4 FIR filters in the
  vendor form (state + FIR blocks + trailer). Read only.
- `.sd` import: shows device name, scene, platform, FIR before anything is
  sent; refuses newer-platform files on older amps; another gain class
  needs `Import anyway`; older files on newer amps say how they are
  converted; the newer platform's fields not taken from files are listed.
  Verified import, FIR optional; result `imported and checked` / `n values
  differ` / `failed`.
- Event log: `Scene stored` / `Scene recalled` for device slots,
  `All scene names cleared`, `Preset file imported` / `exported`.

#### Changed
- The setting `Older files on newer amps` now reaches the import
  (`importPreset(v118Conversion:)` in the core, per import).

### U7 part 2: show files and offline mode

Open and save show files with the system file dialog, work on a show
without amps, then compare and send (spec 8.3, addendum decision 4).

#### Added
- Menu `Save show file …` (desktop: save dialog; iPad: the app's documents,
  shown in the Files app) and `Open show file …` (menu and start screen).
  An opened file joins the library as a new show and opens **offline**.
  Unreadable files and files from a newer app are refused with a message
  and a coded problem (`FILE_SHOW_INVALID`, `FILE_SHOW_NEWER`).
- Offline mode: `Work offline` in the menu of a live show. The show is
  edited on stand-ins built from its states (same screens, no signal,
  nothing goes to the network); grey `OFFLINE – nothing is sent` frame and
  banner with `Connect to amps`. Amps without an IP in a file get one from
  the documentation range to stand in at. A show that was prepared offline
  opens offline again after the app restarts.
- Connecting after offline work never overwrites and never sends: every
  amp is compared first and keeps the show's prepared state until the user
  decides. Banner `n amps differ from the prepared show: nothing was sent`
  with `Compare`: per amp the number of differences, or `no amp answers at
  …`, `another device answers at this IP`, `platform or gain class
  differs`; `Send to amp` / `Send to all (n)` (confirmation lists amps and
  differences; verified import per amp, in parallel; result per amp) and
  `Take from amp` (confirmed; the show keeps what the amp holds). An amp
  that already holds the prepared state leaves the list by itself. Pending
  amps are kept in the library across restarts.
- Scenes offline are stored in the show only; recall changes the show.
  Device slots are written when a scene is updated or recalled while
  connected.
- Event log: offline mode, show file saved, prepared show sent, state
  taken, scene stored, scene recalled.

#### Not yet
- FIR filters of the show are not sent with the prepared state.
- Binding an amp of a file to another discovered amp (other IP or MAC):
  the show binds by IP (MAC checked); rebinding by choice comes later.
- Device slot list and `.sd` import/export under `Amp page › Device ›
  Tools` (next step).

### U7 part 1: show scenes in device slots

Show scenes (design addendum, decision 2 and section 7): stored in the show
and in a fixed device scene slot of every amp; recalled with the device's
own scene recall.

#### Added
- Scenes page (sidebar `Scenes`): `Scenes of the show` with `Save current
  state as scene`. Each entry shows its amps, saved time, `in n amps ·
  slot k` (or `not stored in any amp yet`), the differences to now or
  `active`, `Recall`, and in its menu `Update`, `Rename`, `Delete`.
- Storing or updating a scene saves the amps' current state in the scene's
  slot on every connected amp (device scene save, verified by the slot
  directory read-back). The dialog names the slot and warns not to switch
  the amps off while saving. A new scene takes the lowest slot that is empty
  on every amp, so scenes stored with other software stay; if none is free,
  the dialog lists what would be overwritten. The slot name is the scene
  name in printable ASCII (`Übergang` → `Uebergang`).
- Recall sheet: scene name, amps and number of differences, what changes
  per group (`−6.0 dB instead of 0.0 dB`, `muted`, `group EQ changes`), how
  each amp gets the scene, a note while signal is present (`Whether recall
  briefly interrupts audio is not yet confirmed on real amps`) and a 2 s
  press-and-hold button.
- Recall: device scene recall from the slot (device locked meanwhile,
  limiter check afterwards), then the read-back is compared with the scene.
  An amp whose slot does not hold the scene (added later, names cleared,
  scene renamed or updated while the amp was away) or whose recall left
  differences gets the scene by verified import (workaround), then its slot
  is stored. Offline or busy amps are skipped and listed.
- Result panel per amp (`done`, `sent by import · slot stored`, `n values
  differ`, `offline or busy, skipped`), `Write peak limiters again` for the
  outputs whose peak limiter the firmware wrote, and `Back to previous
  state` after a recall (the states read before it, same verified import).
- Live page: scene buttons at the bottom; each opens the recall sheet.
- Show file: scenes carry `slot` and `storedIn` (optional keys, format
  version stays 1; `doc/show-file-format.md`).
- Core: `ParameterController.recallPreset`, `importPreset` and
  `readSceneDirectory` keep the parameter model in step;
  `ShowEditor.assignSlot`, `renameScene`, `deviceSlotName`.

#### Removed
- The placeholder screen (no sidebar entry leads to an unbuilt screen any
  more).

[open] Whether recall interrupts audio, the real slot count (24 / 40 from
emulator and analysis) and scene save on the newer platform (not run in its
emulator) need a real amp.

### U6 part 2: live page, templates, group bands in the channel EQ

The fixed live page built from the groups (design addendum 5), the show
templates Top/Sub and Monitor (addendum 4.1) and the group's reserved bands
in the channel EQ.

#### Added
- Live page: one column per group in sidebar order with a vertical relative
  fader (mixer taper, fine around 0 dB, 0.5 dB steps), level meter (highest
  member) and gain-reduction bar (deepest member), value with exact entry,
  a state line in words (`relative · confirmed`, `2 deviating`, `1 offline`,
  `Limiter active · Sub L`), `−1 dB` / `+1 dB` and group mute. A fader move
  is one undo step. Tapping a column header selects the group; the docked
  inspector shows its members and group EQ (narrow windows keep the faders
  in view; the inspector button opens the group).
- Amp status strip on top (`All 4 amps, no problems` or the problems that
  count, with their place); a hint line names the channels without a group
  and offers `Create group` (overview in selection mode).
- No groups: empty state with groups suggested from the channel names.
  More groups than fit are paged (`1 / 2`); iPad-sized windows show four
  to five columns with 44 pt buttons and a 48 pt wide fader cap.
- Start screen: `From a template: Top/Sub, Monitor` starts a show with
  empty groups (`Subs`, `Tops`; `Wedges`, `Sidefills`). Channels named like
  a group (`Sub L` for `Subs`) are offered as `Add` on the live page and
  the groups screen.
- Channel EQ: bands the channel's group owns get the group colour (handle
  ring, tile border, layer icon) and a banner (`Band 8 of this channel
  belongs to group Tops`) with `Open group` and `Leave out of group EQ` /
  `Take back in`. Changing such a band asks: `Whole group` (writes every
  member, one undo step), `Only this channel` (leaves the group EQ, then
  writes here) or cancel. A drag on a group band is previewed and asks on
  release. Paste and A/B ask to leave the group EQ first.
- Tests: live page widget tests (11), template and suggestion controller
  test, live page flow (desktop, iPad, on-device integration), goldens
  `live` and `workspace eq group` (8 variants each).

#### Not in this step
- Optional `Master` fader (addendum 5, off by default) and scene buttons
  (U7, show scenes).
- Summation preview (addendum delivery plan U6): needs crossover, delay
  and polarity of a sub/top pair; proposed as its own step.

### U6 part 1: groups

Groups across amps with relative level, mute and a group EQ on reserved
bands (UI spec 6, design addendum 4.2 and 6; decisions of December 2026:
relative volume, 1-4 reserved bands per group with 2 as default, bands in
use are never overwritten, at most one group per channel). The fixed live
page and the show templates follow in part 2.

#### Added
- Overview: `Select` (iPad) or ⌘/Ctrl/Shift-click picks output rows; the
  action bar offers `Group from selection` (name suggested from the channel
  names: `Sub L`, `Sub R` → `Subs`), `Add to group` and `Cancel`. A group
  column tags every grouped channel; the tag opens the group.
- At most one group per channel: a channel that is in another group moves
  only after a confirmation that lists it.
- Groups screen: list of groups with members and relative level, groups
  suggested from channel names (two or more channels with the same stem),
  new empty group. Group page: inline name, delete (member values stay),
  relative level with exact entry, fader, `−1 dB` / `+1 dB`, group mute
  (shows `Mixed` when the members differ), members with their level and
  result (`confirmed`, `sending`, `deviating · set / amp`, `not reached`,
  `offline · nothing sent`, `at range end`), `Retry` per member and
  `Retry all`.
- Group EQ: band count 1-4 (default 2), `Reserve bands` takes the highest
  bands free on every member, `Bands … · change` picks others and shows per
  band on how many members it is in use. Per reserved band: on/off,
  peaking / low shelf / high shelf, frequency, gain, Q; computed curve of
  the group's bands. Bands in use on a member (or owned by another group)
  are listed and never written until the user takes them over (the
  confirmation shows the old value) or leaves the member out of the group
  EQ. HP/LP and all other bands are never written by a group.
- Sidebar: groups with their relative level (order = live page order),
  `+` for a new group, `All groups`.
- Inspector: group page shows the members with level, mute and state and
  the group EQ curve; a grouped channel shows its group and relative level.
- Next-step hint `build groups` once the amps are named and placed.

#### Changed
- Group writes go through the fleet's verified writes: one transaction per
  amp, all amps in parallel, each member read back on its own. A fader move
  is relative to where every member stood when the move started; a member
  at the end of its range is clamped and flagged. Device function 93
  ("group volume" in the vendor's function list) is not used: its payload
  is not documented.
- Undo: a group change over several amps is ONE undo step (compound step);
  undoing it also brings the group's offset and mute back.
- Overview table: with groups in the show the name column is 10 px
  narrower and the signal header no longer wraps.

### U8: network setup

Network setup of newer-platform amps (DHCP or static IP) with a confirm
step and an app-side way back (UI spec 9.1). Apply timing and persistence
on real amps are not confirmed yet.

#### Added
- `Device` page section `Network` (newer platform): address mode, IP,
  subnet mask and gateway as read from the amp (function 4, read only),
  `Read again`, `Change network …`, and a note when the amp reports an IP
  problem.
- Network setup dialog: DHCP or static with field checks (address format,
  contiguous mask, network/broadcast address, reserved ranges, gateway in
  the subnet, address already used by another amp) and a warning when this
  computer has no address in the new subnet; then a confirmation with now
  → new and the effects.
- `NetworkChange` (app layer): sends the setup as a broadcast with the
  amp's MAC (as the vendor software does), waits for the amp at its new
  address, moves it in the show (label kept, read again read-only) and
  reads the setup back. Not found within 15 s (placeholder): sends the
  previous setup back the same way. `Search again` looks for the MAC
  without sending anything. Outcomes in the event log.
- Discovery list: `Set up network …` for a newer-platform amp with the IP
  problem flag that is not open (no known setup, so no automatic way back;
  the confirmation says so), and `Open amp` once it answers.
- Discovery probes can include extra addresses once (the new static IP),
  without adding them as manual IPs.
- Demo: the newer-platform demo amp has a static setup and follows a
  network change.
- Tests: flow unit tests (moved, DHCP, sent back, not found + search again,
  no way back, invalid), widget tests (section, form checks, change and
  page follows, discovery list), flow `network setup` (also on the Mac
  runner), goldens of the confirmation in all eight variants.

#### Changed
- UI spec: network settings are no longer excluded (section 9 and new 9.1),
  discovery hint and the IP problem help text point to the setup.

### U4 part 2: FIR panel

FIR of every output (UI spec 5.4, dangerous actions spec 9): read, load
from a file, remove, bypass, with read-back verification.

#### Added
- FIR panel in the amp page (FIR block of outputs): name from the device,
  `512 taps · 10.7 ms at 48 kHz (assumed)`, computed magnitude curve,
  active/bypassed switch (verified single command), `Load file…`,
  `Remove`, `Read back`, and `Load previous` (the FIR in place before the
  last load or remove, same confirmation: undo per addendum 8). The FIR is
  read when the panel or an output's EQ editor opens.
- Load is confirmed in a dialog: amp and output, file name and number of
  values (zero padding shown), preview curve, editable name (printable
  ASCII, max. 32), "mute the output during the transfer" (default from
  settings). Then: progress with status text, read-back compared with
  tolerance 1e-6, result `loaded and read back: matches (largest
  difference …)` or the coded problem at the spot with `Send again`. A
  freshly loaded FIR stays bypassed (factory state); the panel says so.
- Coefficient files (`lib/app/fir_files.dart`): .txt/.text/.csv through
  the system file dialog (`file_selector`, new dependency; macOS
  entitlement `files.user-selected.read-only`). Unusable files show
  `FIR_FILE_INVALID` with the reason (line number); Excel files get "save
  as CSV". No file names in problems or diagnostics.
- `Fleet.readFir/loadFir/removeFir/setFirBypass`; FIR failures are derived
  problems in the problem center (top bar counter) and clear with the next
  good read or transfer; event log entries `FIR loaded/removed/failed`.
- EQ graph of outputs: the FIR as a dotted curve (legend `··· FIR
  active/bypassed`), included in the total and the phase/group delay while
  active (`FrequencyResponse.fir`, `ChannelEqResponse.firTaps`).
- The total phase and group delay leave the active FIR's latency (largest
  tap) out, labelled `FIR latency … ms left out of phase`; otherwise a
  linear-phase FIR wraps the phase every ~190 Hz.
- Block chain tiles: summary parts on their own line (`HP 30 Hz` /
  `LP 100 Hz`), numbers kept with their unit, full text in a tooltip; an
  output's matrix block lists only its inputs. The EQ editor opened from HP/LP is titled
  `Crossover (HP/LP) and EQ`.
- Demo: the tops of the first amp carry a linear-phase FIR, active; other
  outputs have the factory state (pass-through, bypassed).
- Tests: FIR response maths, file reading, 10 widget tests, FIR flow
  (desktop, iPad, on-device integration), golden `workspace fir` (8
  variants); EQ goldens regenerated (FIR curve).

#### Not in this step
- .xls import: the only pure-Dart BIFF reader found (`excel2003` 1.0.0, MIT)
  is very new and could not be vetted here; save as CSV instead.
- The progress bar is indeterminate: the transfer reports no percentage.

### U5: dynamics, output and device

Editors for the output chain's noise gate, limiters and output stage, and a
`Device` page per amp (UI spec 5.5 and 9; placement agreed in the project
thread, Dec 2026).

#### Added
- Output chain: `Noise gate` block after the matrix (the device has one
  gate per output, none per input; where it sits in the DSP is not known),
  `Limiter` and `Output` blocks with editors instead of read-outs, and a
  `Dyn. EQ` block before the limiters on the newer platform when "Show
  unconfirmed functions" is on.
- Limiter panel: RMS threshold (Vrms), attack, release (× attack, as
  stored), auto (newer platform; sets 16 ms / 16 and locks both fields),
  bypass; peak threshold (Vp), hold, decay, bypass. Written by the core's
  limiter engine, every field shows the read-back. Live gain reduction bar
  from the heartbeat. Peak limiters marked unverified show `Write again`
  (re-writes the stored threshold) and `Measured, fine` (nothing sent).
  Peak overshoot hint. Value ranges labelled as placeholders.
- Noise gate panel: on/off (both platforms), threshold in dB (newer
  platform, single command 87); older platform says the threshold is fixed.
- Output panel: output mode Low-Z / 70 V / 100 V with a confirmation that
  names amp, channel and effects; 70 V and 100 V need the mode typed. Newer
  platform: single command (70 V also sets the high-pass to 100 Hz,
  emulator); older platform: full verified import (workaround), peak
  limiters unverified afterwards. Load (Ω). Polarity shown with a pointer
  to the level card, its one place.
- Dynamic EQ panel (unconfirmed function): bypass, attack, hold, release
  and knee per band (single commands, band index clamped to 0..3 as a
  workaround for the firmware's missing check); points and crossovers shown
  raw, read only.
- `Device` page next to the channel selector: identify (newer platform,
  app turns it off after 30 s), serial number, operating hours and MAC
  (function 71, read only), rotary lock, standby (asks first while outputs
  carry signal).
- Inspector: `Limiter reducing · −x dB` in the live values while an
  output's limiter reduces.
- Core: `ParameterController.setLimiter`, `setOutputMode`,
  `refreshPeakThreshold` keep the parameter model's sync states in step
  with the adapter engines; `IdentifyControl.onAutoOff`;
  `Fleet.setLimiter`, `refreshPeakThreshold`, `dismissPeakUnverified`,
  `setOutputMode`, `readDeviceInfo`, `readIdentify`, `setIdentify`.
- Demo amps: limiter, gate and load values; the first amp's Sub L limits a
  little; the newer amp has a serial number; the unverified-peak scenario
  marks the real model.

#### Changed
- Block chain tiles spread evenly over their rows and show two summary
  lines, so summaries are no longer cut off.

#### Not in this step
- Threshold check against the amp class and expected real voltage (needs
  the class maximum in the core and the expected-class setting).
- Limiter, output mode and identify are not undo steps (own engines).
- Bridge mode (meaning of the byte [derived]).

### U4 part 1: EQ editor

High-pass, low-pass and the eight parametric bands of every input and
output in one editor with an exact computed curve (UI spec 5.3, design
addendum 8–10, mockup `doc/design/channel_eq.png`). FIR follows in part 2.

#### Added
- Computed response (`lib/core/model/filter_response.dart`): biquads for all
  documented types by type code: HP/LP Butterworth 12/18/24/36/48, Bessel
  12/24/48 (phase-matched), Linkwitz-Riley 12/24/48; parametric peaking,
  low/high shelf, allpass 1st/2nd order, generic low/high (Q), Butterworth
  and Bessel low/high (RBJ cookbook, bilinear transform with prewarping,
  48 kHz assumed). Magnitude, phase (with channel delay and output
  polarity) and group delay on a 384-point log grid. Labelled "computed"
  everywhere; the parametric types and the Bessel normalisation are
  [derived] until checked on hardware.
- `EqWorkbench` (`lib/app/eq_workbench.dart`): the response per channel is
  computed in the model and cached until the bands, bypass, delay or
  polarity change (never in `build()`); A/B sets; EQ clipboard.
- EQ editor (`lib/ui/widgets/eq/`): graph with grid, glowing total curve,
  faint single bands, numbered handles (HP/LP labelled); drag = frequency
  and gain, scroll or pinch = Q, Shift = fine, double-click = exact values,
  Ctrl/Cmd + scroll = frequency zoom, range ±3/6/12/24 dB, cursor read-out;
  optional phase or group-delay graph below; band strip with on/off
  switches; band detail with type picker (HP/LP: only the 11 documented
  slopes, grouped by family), frequency, gain and Q with drag and entry;
  channel bypass.
- Set vs amp per band: a value the amp did not take shows both values at
  the band with "Set again" and "Accept amp value" (problem centre entry as
  in F1b).
- A/B of the parametric bands (B starts as a copy; switching writes the
  other set band by band and reads it back; not click-free, said so).
- Copy / paste EQ between channels and amps, with a confirmation that
  names the number of bands; HP/LP only when ticked.
- Inspector: small computed response curve; a tap opens the EQ.
- Demo amps carry a plausible tuning (subs and tops on Demo Amp 1).
- Sim amp: `clampFilterGainAboveDb` models a device that clamps a band.

#### Changed
- Filter bands are single-command parameters now (codes 30–34 through the
  parameter controller): only fields that differ are sent, values before
  the type when a band is switched on, verified by read-back, merged while
  queued (P1 coalescing), so a curve drag keeps at most one write waiting.
  Limits are checked on the changed fields only (a stored Q = 0 on a
  disabled HP/LP stays). A drag is one undo step (`Fleet.setBands` with
  `undoBefore`).
- The HP/LP and PEQ blocks open the editor instead of the read-only list.

#### Tests
- `test/core/filter_response_test.dart`: −3 dB Butterworth corners and
  slopes, Linkwitz-Riley −6 dB and flat LP+HP sum, Bessel poles and corner
  phase (reference from numpy), every parametric type, delay/polarity.
- Band writes in `test/parameter_controller_test.dart` (delta commands,
  coalescing of 40 drag values, clamped gain = deviating, limits).
- `test/ui/widgets/eq_test.dart` (15 tests), flow `eqFlow` (headless and
  on the Mac runner), goldens `workspace_eq_*` in all eight variants.

### F1b: problems at the spot, counter, help pages, diagnostics

The user always sees why something does not work and what to do
(decision 2026-12-11: message at the affected spot plus a counter in the
top bar; the log no longer opens by itself).

#### Added
- Error catalogue texts: title, cause and next step for all 82 problem
  codes in English and German (`lib/ui/problem_texts.dart`, ARB keys
  `problem<Code>Title/Cause/Action`); a test checks every code in both
  languages.
- `ProblemCenter` (`lib/app/problem_center.dart`): the problems that are
  true right now, derived from the fleet (amp offline / no answer /
  unsupported / communication problem / used by another controller /
  live values stale, channel protection, short, DC, power, temperature,
  open load, values the amp did not take or could not be verified), the
  network (port in use, socket lost) and one-off reports (mute all that
  did not reach every amp, unexpected errors, show not saved). Solved
  problems drop off by themselves; it notifies only when the list changes.
- Top bar counter: number of current warnings and errors in the colour of
  the worst. Tap: compact list (title, amp and channel, since when); an
  entry jumps to its spot (amp page on the channel, or the amp's card),
  "Full log" at the bottom opens the event log.
- Messages at the spot: the amp's card shows its own problem with cause,
  next step, Help and Try again; network problems show at the top of the
  overview with Try again (`AppController.retryNetwork`).
- Help page per problem (offline): what happened, what you can do,
  details (IP, setting, set value, amp value, range, attempts …), code and
  technical text to copy, "Save diagnostic file", and the fitting action
  (try again, set again, accept the amp's value, show me).
- Event log on disk (`FileLogStore`): JSON lines, one file per app start
  and day, kept 7 days and at most 5 MB.
- Diagnostic file (`Diagnostics`): app version, system, mode, network,
  per amp IP / platform / firmware / health / session and heartbeat
  counters, current problems and the last 2000 log events (from disk).
  No show names or amp labels. Saved to Downloads (macOS, Windows) or the
  app's documents (iPad, visible in the Files app); without a folder it
  goes to the clipboard. Buttons in every help page and in the log.
- Global error handler (`installErrorHandlers`): framework and uncaught
  async errors are logged as `APP_UNEXPECTED` with the top of the stack
  and listed until cleared; the same error within a second counts once.
- App lifecycle: after more than 2 s in the background every amp is read
  again (read only) and the log says so (`DEV_RESUMED`).
- `Fleet.acceptDeviceValue`.
- iOS and macOS `NSLocalNetworkUsageDescription`; iOS file sharing for
  diagnostic files; macOS Downloads entitlement.

#### Changed
- The event log panel no longer opens by itself on errors; coded events
  read as their catalogue title.

### CI: three Mac runners, path filters

#### Changed
- *Build macOS + iOS* is split into *Build iOS* (any self-hosted Mac
  runner) and *Build macOS + UI tests* (only the runner labelled
  `open-dsp-ui`), so they run in parallel.
- Platform builds after a push to `main` run only if app or platform files
  changed (`lib/`, `macos/`, `ios/`, `windows/`, `integration_test/`,
  `assets/`, `pubspec.*`, `l10n.yaml`, `ci.yml`). Manual runs always build.
- The emulator workflow now runs by itself after pushes to `main` that
  touch `lib/core/`, its tests, bridges or runner scripts
  (`OPEN_DSP_EMULATOR_AUTORUN=false` switches it off).

#### Added
- `tool/emulator_runner/add_runners.sh` adds runners 2 and 3 on the Mac;
  doc/emulator_integration.md explains which jobs must not share a Mac and
  how labels keep them apart.

### M11: new device functions in the core (newer platform)

Everything the emulator analysis E1 proved for the newer platform (v119),
core only; the UI follows in U5 (network setup in U8). Proven in the
newer-platform emulator (write + read-back), not on hardware.

#### Added
- Single commands with read-back on the newer platform for what needed a
  full state import before: rotary/display lock (17), source (11, 0..3),
  gain matching per source (62, level + delay together), source and
  speaker names (77), input priorities (80, all four bytes together),
  analog input (79, new parameter). `DeviceParameter.writePathOn(generation)`
  picks the path; v118 keeps its verified import.
- Read-only parameters: amplifier gain per output (`amplifierGain`, dB) and
  the dynamic EQ crossover frequencies.
- Dynamic EQ single commands (19-24) and block command (53) with the
  firmware's ranges (attack 1-65535 ms, hold 1-500 ms, release 1-2000 ms,
  knee 1-100). `DeviceParameter.unconfirmedFunction` marks the dynamic EQ:
  the meaning of its four values per band is unverified, the UI keeps it
  hidden.
- RMS limiter auto (48): `LimiterTarget.rmsAuto`, `LimiterState.rmsAuto`.
  Auto on also writes attack 16 ms and release 16; while auto is on,
  attack and release are locked unless the same write turns it off.
- Identify (83) with the explicit set form (status 0 + 0/1) and read-back;
  `IdentifyControl` turns it off after 30 s (the emulated firmware has no
  timeout).
- Device info (71, read only): IP, MAC, serial, name, run time in minutes,
  identifier. Customer name (60) read and verified write.
- Network setup (4): `NetworkConfig` decode/encode with checks of static
  addresses, `NetworkConfigurator` (broadcast with the MAC like the vendor
  software, then discovery until the device answers at its new address).
  When the device applies the setup and whether it keeps it is unverified.
- Change notices decoded for the new single commands (static analysis).
- Simulated amp (newer platform) models all of the above; `SimNetwork` can
  move an amp to its new static address.

#### Changed
- RMS release is documented as a multiple of the attack time ("x attack",
  2..32 on the newer platform), not milliseconds.
- Workarounds for firmware behaviour: every new command sends its exact
  body size (the firmware checks no lengths), dynamic EQ band index only
  0..3 (band 4 writes into the next channel), analog input and source only
  0..3, function 71 is never written, function 78 is not used (it forces a
  /24 mask and .1 gateway).
- Newer platform UI: the priority chain is writable now (single command)
  instead of read only.

### F1a: error codes in the core

Base of the error management (error catalogue, doc in the project; UI,
help pages, log on disk and diagnostics export follow in F1b).

#### Added
- `lib/core/problem/`: `ProblemCode` (72 stable codes such as
  `NET_PORT_IN_USE`, `WRITE_NO_ACK`, `DEV_COMM_ERROR`, `CH_SHORT_OVERLOAD`,
  `IMPORT_PLATFORM_MISMATCH`, with scope, default severity and whether it
  is worth error reporting), `AppProblem` (code, typed facts, English
  technical text), `ProblemException`, `DeviceCommException`.
- Every result type with an `error` text now also carries `problem`:
  `TransactionResult`, `ParameterWriteResult`, `ImportResult`,
  `DeviceApplyReport`, `LimiterWriteResult`, `LimiterCheckReport`,
  `PeakRefreshResult`, `PresetSlotResult`, `FirReadResult`,
  `FirWriteResult`, `MemberResult`, `AmpSendResult`, `FleetMuteResult`.
  The `error` texts stay unchanged.
- `ValidationException` carries a code and facts (parameter, value,
  range): `WRITE_OUT_OF_RANGE`, `WRITE_NAME_INVALID`,
  `LIM_ABOVE_CLASS_MAX`, `IMPORT_PRESET_INVALID` (field paths only, never
  values), `IMPORT_PLATFORM_MISMATCH`, otherwise `WRITE_INVALID`.
- `SessionTimeoutException` carries `WRITE_NO_ACK` / `WRITE_NO_READBACK`
  (or `FIR_NO_READBACK`, `SCENE_DIR_UNREADABLE`) with host and attempts.
- `DeviceIdentity.supportProblem`: why a device is not controlled
  (`DEV_UNSUPPORTED_FIRMWARE`, `DEV_UNSUPPORTED_LAYOUT`) with name,
  firmware digits and issue kinds.
- `DeviceMonitor.problems`, `MonitorStats` (heartbeats parsed, timed out,
  failed, unreadable), `SessionStats.sendErrors` and
  `transactionsFailed`, `DeviceDiscovery.problems` and `probeErrors`.
- `Fleet.onProblem` and `Fleet.networkProblem`; the event log stores the
  code of a problem (`LogEvent.code`, in the diagnostic line) and has
  `EventLog.addProblem`; `AppController.transportProblem`.

#### Fixed
- A send the operating system refuses (no route, interface gone) no
  longer escapes as an unhandled `SocketException` up to the control that
  triggered it: the UDP transport throws `TransportException`
  (`NET_SEND_FAILED`), the transaction stops at once with a failed result,
  and discovery skips that target.
- The UDP socket's own errors and its closing (interface gone, sleep) are
  reported (`NET_SOCKET_LOST`) instead of being ignored.
- Opening the network when another program holds port 45454 reports
  `NET_PORT_IN_USE` (errno 48 / 98 / 10048) instead of a raw exception
  text. The socket is now bound without address reuse, so a second
  program on the same port is refused instead of silently sharing the
  amps' replies.
- Failed transactions reach the device state: three in a row (no answer,
  refused send) show the amp as `error` with `DEV_COMM_ERROR`; the next
  confirmed write clears it. `DeviceMonitor.reportError` was never called
  before.
- Heartbeat failures are counted instead of swallowed; a heartbeat of an
  unknown length is accepted as a reply (the amp is there), counted, and
  reported once after three in a row (`DEV_HEARTBEAT_MALFORMED`) instead
  of silently timing out.
- A device with a blocking identity issue but a known platform (for
  example another flow letter) showed its channel table and was polled;
  it now shows as unsupported with its reason, and nothing is sent to it,
  not even the heartbeat poll.

### P2: live values repaint only their own cells (UI)

#### Changed
- Heartbeats no longer notify the fleet: `FleetDevice.telemetry` is backed
  by a per-amp notifier (`telemetryListenable`), and only the live cells
  listen to it (overview meters, GR/Vpk/temperature, channel status, the
  PSU temperature in the amp header, the inspector's live values). Before,
  every heartbeat (5 Hz per amp) rebuilt the whole app from the root.
- Level meters paint on their own layer (`RepaintBoundary`).

Measured in the widget test harness, 4 demo amps on the overview, one
second: app notifications 20 → 0, element rebuilds ~13,000 → ~1,100.

### Documentation: README

#### Changed
- README rewritten for the current state: product, status per track,
  architecture, supported platforms, build/run/test, CI, docs index and
  license. It no longer describes milestone 1 only.

### P1: write coalescing and urgent mute (core)

#### Changed
- Latest value wins: a single-command write for a parameter set that has
  not planned its commands yet takes the newest value instead of queuing
  another transaction; merged calls share one result. A 60 Hz fader drag
  now keeps at most one transaction running and one waiting per parameter
  set; every value that is sent is still verified by read-back.
- Minimum gap of 50 ms (placeholder, `ParameterControllerConfig
  .minWriteInterval`) between writes of the same parameter set, so one
  drag gives about 20 verified transactions per second on a fast network
  (was one per event).
- Device queue with an urgent lane: writes that include a mute or standby
  run right after the running job, ahead of queued normal jobs, but never
  ahead of a queued import or recall (those may set the same value).
  Urgent writes keep their order among themselves and skip the gap.

Measured against the simulated amp, one second of 60 Hz drag with a mute
in the middle, latency 1-5 ms / 1-40 ms: transactions 61 → 28 / 61 → 7;
mute confirmed after 167 ms → 5 ms / 4.5 s → 0.1 s; last drag value
confirmed 0.3 s → 24 ms / 8.2 s → 0.13 s after release. Real-device timing is not known.

### U3a: shell and design language (part 2)

#### Added
- Every session is a show (addendum decision 3): shows live in an app
  library (`shows/` in the app's support folder, show file format v1 plus
  `library.json`), are saved when created, every 30 s when something
  changed, when the app goes to the background and when it quits. Writes
  go through a temporary file. Opening a show opens its amps read only;
  amp states in the show are snapshots of the last read. The demo show is
  never saved. File dialog import/export follows with the offline mode
  (U7).
- Start screen (addendum 4.1): New show, Find amps (new show with the
  discovery list), the shows of the library with date and amp/group/scene
  counts, delete with confirmation, `Open demo show` link. Menu
  `Close show` returns to it. Templates (Top/Sub, Monitor) follow with
  groups in U6.
- Inline renaming (addendum 4.2): double-click or long press on the show
  name (sidebar), an amp name or its location (overview card) or a channel
  name (overview row; written to the amp through the verified import
  workaround). Enter keeps, Escape cancels, empty names are not taken.
- Next-step hint (addendum 3): one line above the event log (find amps,
  name amps, add locations, name outputs), `Hide` per show, setting
  `Show next-step hints` (default on).
- Settings are stored as `settings.json` in the app's support folder
  (`path_provider`); a missing or broken file gives the defaults.

#### Changed
- Manual IPs belong to the open show instead of the settings; an amp
  joins the show's amp list once its state is read (same MAC at a new IP
  stays the same amp).
- Sidebar header shows the show name and its save state.
- Test harness: `mode: null` starts on the start screen, `library:`
  injects a show library, each live fleet gets its own socket on the
  shared simulated network.

### U3a: shell and design language (part 1)

#### Added
- Shell after the design addendum: sidebar (Show: live page, overview,
  scenes; amps with health dot; groups; settings at the bottom; drawer
  below 720 px), top bar with title, sync pill, undo/redo, connection
  state (demo show / connected to n amps / no amp), mute all, UI lock,
  inspector toggle and a menu (open/leave demo show, settings, about),
  docked inspector from 1180 px (bottom sheet below). Live page and scenes
  are placeholders that name their milestone (U6, U7).
- Inspector: selected channel with large level value, fader (one write
  and one undo step per drag), mute, delay in ms and metres, polarity,
  live values of outputs (Vpk, A, estimated Ω, temperature, GR, status)
  and the signal flow as a list that opens a block on the amp page.
- Block chain on the amp page as navigation: inputs source → HP/LP → PEQ
  → matrix, outputs input → matrix → HP/LP → PEQ → FIR → limiter →
  output. Every tile shows a summary of the read-back with its state;
  blocks without an editor yet (HP/LP, PEQ, FIR, limiter, output) show the
  read values only.
- Undo/redo (addendum 8): every confirmed write is one step (limit 200),
  ⌘/Ctrl+Z, ⇧⌘Z / Ctrl+Y and top-bar buttons. Undo writes the value that
  was confirmed before; if the amp shows a different value now, a dialog
  asks before overwriting. Off while the UI is locked. Undo/redo events in
  the log.
- Mute all restore: the 2 s hold mutes all outputs and remembers the
  previous states per amp (in memory until the app quits). The button then
  reads "Muted · restore" and the next 2 s hold restores exactly those
  states; amps that are offline keep their entry. Without stored states it
  reads "Unmute all".
- Widgets `Panel`, `SectionLabel`, `StatusDot`, `Pill`; level meter with
  peak hold; tests for contrast, sidebar, inspector, block chain, undo and
  restore (`test/ui/widgets/shell_test.dart`).

#### Changed
- Theme uses tokens v2 (graphite canvas, accent #34D3BF, layered surfaces,
  spacing, radii and motion tokens); `text3` lightened to #828C9B to meet
  4.5:1. Numbers use Inter tabular figures, large values and titles Inter
  Display; JetBrains Mono removed (fonts, NOTICE, licence registry).
- Mute all: 2 s hold with progress ring, compact pill in the top bar.
- Overview: one shared column header, selectable rows that fill the
  inspector, amp cards as panels with a health dot; current and load moved
  to the inspector.
- Channel workspace: tabs replaced by the block chain; channel selector
  and health on top; quick controls move into the inspector when it is
  docked.
- Demo mode moved from the top-bar switch into the menu (addendum
  decision 4).
- Goldens regenerated.

### Design addendum (documentation)

#### Added
- `doc/ui-design-addendum.md`: decisions after the design review (three
  storage terms Show / Scene / Speaker preset, show scenes recalled through
  device slots, every session is a show with autosave, connection state
  instead of the Live/Offline/Demo switch, one group per channel, fixed live
  page built from groups, Setup/Operate modes), shell with sidebar and
  inspector, start screen, amp page with speaker preset bar and block chain,
  group creation from selection, scenes with hold-to-recall, mute all with
  2 s hold and restore, undo/redo, A/B, app-computed pro tools, design
  language with dark tokens v2, new milestone U3a.
- `doc/design/`: static mockups of the new screens and a before/after
  comparison.

#### Changed
- `doc/ui-spec.md`: points to the addendum; mute all now 2 s hold with
  restore of previous mute states; U3a added to the delivery plan.

### U3: channel workspace

#### Added
- Channel workspace (UI spec 5), opened from a channel name on the
  overview (that output) or the workspace button of a card (In 1). Header
  with back to the overview, amp state and a channel selector
  `In 1-4 | Out 1-4` with the channel names. Navigating away closes it.
  Opening it re-reads the amp (read only, spec 7.4); differences show as
  `changed on device` and go to the event log.
- Quick strip per channel: name (16 ASCII characters, dialog with
  counter), level, mute, delay in ms with metres at 343 m/s, polarity on
  outputs. Every value is the read-back, with its own sync glyph and a
  semantics label (name + value + unit + state).
- Input & routing (inputs): source, priority chain (first, second,
  backup, one switch-over threshold, shown as a one-line flow) and gain
  matching per source. Only the sources the amp offers are listed
  (older platform: analog + AES; newer platform: analog + the plug-in
  card, derived from the name); a stored source the amp does not offer
  stays visible and marked. These fields have no known single command
  and go through the verified full import (workaround), which the page
  says. On the newer platform the priority chain is read only, because
  that platform does not take it from an import (emulator).
- Matrix 4×4 (inputs across, outputs down): level and mute per cell with
  its own sync state; muted cells show `M` and a different fill. A tap
  opens a fine-adjust dialog (type, drag, ±1 dB, mute). The row or column
  of the selected channel is marked.
- Filters & EQ and Dynamics tabs are placeholders until U4/U5.
- `Fleet.setParameter` / `FleetDevice.writeBlock`: one write path for
  every workspace parameter; values the core refuses are logged as
  failed writes, nothing is sent. Failed writes now carry their reason in
  the event log.
- Demo amps: input names, sources, priority chains, gain matching and a
  matrix. The newer-platform demo amp names firmware 119 (the platform
  refuses imports of states that name an older version).
- Tests: workspace widget tests, flows for the workspace (both platforms,
  German) and the matrix (desktop and iPad size, also in
  `integration_test`), goldens for routing and matrix in all eight
  variants.

#### Changed
- Selected chips and segments use the accent colour (spec 11.1) instead
  of the group colour; numeric fields centre their value in the 44 pt
  target. Overview goldens updated (workspace button per card).

### U2: fleet overview

#### Added
- Discovery list (top bar radar button, opens by itself in live mode
  without amps): probes the broadcast address and every manual IP, every
  4 s while shown and never while closed. Per entry: name, IP, MAC (or
  `no MAC`), list status, network online, `Check IP configuration` hint
  (the app never changes IP settings), seen n s ago / not seen since.
  The same MAC at a new IP is offered as the same amp; opening it there
  replaces the old entry and keeps the label. Empty state with a
  checklist after two unanswered probes. Manual IPs moved into the list.
- `Fleet` creates a `PlatformAdapter` + `ParameterController` per opened
  amp: one full state read on connect, the 10 s idle re-read, and a full
  re-read when an amp comes back online (differences logged as `changed
  on device`; nothing is re-sent). Parameter counts feed the device state.
- Amp cards per UI spec 4: gain class and I/O from the name, IP, scene
  name, PSU temperature; per channel speaker name, signal meter, GR, Vpk,
  A, Ω estimate, temperature, status; desktop table, compact cards on
  iPad portrait. `connecting…` with values hidden until the first state
  read; offline cards dimmed with `offline since`, Retry and no live
  values; no-answer cards with Retry.
- Quick controls, each with its own sync glyph and verified by read-back:
  output mute, output volume (click to type, or drag: one write when the
  drag ends), standby per amp (confirm dialog when an output carries
  signal).
- Mute all / unmute all in the top bar: press and hold 1 s, every output
  of every controllable amp in one verified transaction per amp, result
  per amp in the log and summed up in a snack bar. Hidden while the UI is
  locked.
- Demo amps get neutral names in the documented scheme, speaker names,
  scene names, volumes and one muted output; the demo heartbeat follows
  mute and standby.
- Event log: write confirmed / device kept another value / not
  confirmed, mute all, unmute all, changed on device.
- Tests: `test/ui/widgets/overview_test.dart` (read-only connect, ranges,
  drag, standby, offline and re-read, mute all with an offline amp,
  discovery list, IP change, empty state, retry), flows
  `quickControlsFlow`, `muteAllFlow`, `discoveryFlow` (also in
  `integration_test/`), goldens for the discovery list in all eight
  variants; overview goldens updated.

#### Changed
- CI: `Build macOS + iOS` (self-hosted Mac) starts in parallel with the
  Linux tests instead of after them.

#### Not yet
- Optional output-level column (Vpk relative to the class maximum): the
  core has no maximum voltage per gain class yet.
- Device settings drawer, user labels and rack headings (U5 / U7).

### U1: app shell

#### Added
- App shell (`lib/ui/`): top bar with fleet sync summary, Live/Demo mode
  switch, UI lock and overflow menu (Settings, About); navigation rail on
  wide windows, bottom bar below 720 px; bottom event log that opens by
  itself on errors; `Cmd/Ctrl+,` opens settings; macOS app menu with About
  and Settings.
- Design tokens from UI spec 11.1 (`AppTokens`, dark default and light),
  type scale 11.3 with bundled Inter and JetBrains Mono (SIL OFL 1.1).
- State widgets: `HealthBadge`, `ParameterStateGlyph`, `ChannelStatusChip`,
  `UnconfirmedMarker`, `LevelMeter` (hatched when stale),
  `SyncParameterField` (shows the read-back value, numeric entry with `,`
  or `.`, range check), `HoldButton` (press and hold with progress ring).
- Localisation English/German with `flutter gen-l10n` (`lib/l10n/*.arb`,
  generated files committed); engine enums get their words in the UI
  layer; numbers in the locale's format.
- `AppController` (settings, mode, event log, UI lock), `Fleet` (manual IPs
  incl. loopback for the emulator bridges, discovery read, one
  `DeviceMonitor` per amp, `no answer` after 3.5 s; connecting only reads)
  and `DemoFleet` (four simulated amps, three older and one newer
  platform, scenario picker for every device state of spec section 7).
- Settings skeleton (spec 14.1), About page with version, copyright and
  `showLicensePage()`; the font licences are registered with
  `LicenseRegistry`.
- UI test infrastructure (`doc/ui-testing.md`): stable keys
  (`lib/ui/keys.dart`), test harness on the demo fleet with fake time,
  widget tests, user flows (`test/ui/flows/flows.dart`, run headless in CI
  and on a device via `integration_test/`), 24 golden pictures (dark/light,
  English/German, desktop/iPad), ARB completeness check.
- CI: "Build macOS + iOS" also runs `integration_test` in the macOS app
  window (self-hosted Mac runner).

#### Changed
- `SimulatedAmp` and `SimNetwork` moved from `test/support/` to
  `lib/demo/` because the demo mode ships them (old paths re-export).
  New `SimulatedAmp.answerHeartbeats` for the stale-telemetry scenario.
- App version in `pubspec.yaml` set to `0.1.0+1` (shown as pre-release
  until `v0.1.0` is tagged).

#### Not yet
- Settings are kept in memory only (saving per platform follows).
- Network scan and discovery list (U2), UI lock PIN, network interface
  selection, hardware check status page.
- `integration_test/` is not run on Windows or iPad yet.
### CI

#### Changed
- "Build macOS + iOS" runs on the self-hosted Mac runner
  (`[self-hosted, macOS, open-dsp-emulator]`) instead of `macos-latest`:
  GitHub-hosted macOS jobs were cancelled after 15 min without a runner
  (capacity). Still only on main and by hand, never on pull requests.

### UI specification: testability rule

#### Changed
- `doc/ui-spec.md` section 15 states explicitly that the whole UI is tested
  automatically with Flutter: stable keys and semantics on every control,
  no real I/O in widgets, tests in the same PR as each UI milestone, where
  each suite runs (Linux CI vs Mac runner).

### UI specification revised before U1

#### Changed
- `doc/ui-spec.md` checked against the core after M10 and the live
  observation: read-only connect principle, discovery list (MAC, status, IP
  problem flag), `connecting` and `no answer` states, offline after 3.5 s,
  newer-platform status codes and change notices as observed, import
  conversion options, show scenes and multi-amp send, demo mode, UI lock,
  settings, About with `showLicensePage()`, localisation EN/DE, delivery plan
  updated (section 19 lists the revision).

### Milestone 10: show file

#### Added
- `lib/core/show/`: show (project) file holding several amps, groups across
  amps and show-level scenes. Format documented in `doc/show-file-format.md`
  (JSON, `format` = `open-dsp-show`, `formatVersion` 1; newer versions are
  refused; states and FIR taps stored byte for byte as base64).
- `ShowFile`, `ShowAmp` (id, label, location, MAC from discovery bytes
  64-69, IP, platform v118/v119, full state, optional FIR per output),
  `ShowGroup`, `ShowScene`; consistency checks on read.
- `ShowEditor`: offline editing with the platform's limits (also filter
  bands, limiter fields and output mode, which reach the device with the
  verified import), FIR per output, groups (relative volume with clamp
  report, mute, PEQ reserving 1-4 bands; bands in use or reserved by
  another group are recorded as conflicts and never written until the user
  takes them over or excludes the member), scenes (store, update, recall
  offline).
- `ShowBinder`: binds show amps to discovered devices by MAC, then IP;
  checks platform and gain class, refuses blocked names, one device per amp.
- `ShowDiff` / `ShowSync`: diff against the device (parameters, other
  fields by name, FIR; fields a platform does not take from an import are
  marked), send through the adapter's verified import with a fresh read and
  diff afterwards (refused if the device changed since the diff the user
  saw), send to several amps in parallel, take from device, capture and
  backup.

#### Changed
- `ParameterCommands.validateValue()`: the value checks of
  `ParameterController` moved here so offline edits use the same checks.
- `doc/ui-spec.md` 8.3: binding by MAC first; nothing is sent if the device
  changed after the diff.

### Engine: values observed from another controller program vs the emulators

Another controller program was run unchanged against our v118 and v119
emulators (black box, Dec 2026). Everything below is observed behaviour
against an emulator, not confirmed on a device; code comments say so.

#### Added
- `DiscoveryInfo`: decodes the 15 info bytes of a discovery reply: MAC
  (64-69, `mac`, `macText`, `deviceKey`), list status code (74,
  `DiscoveryStatus`), network online (75 == 6), IP problem flag (76).
  `DeviceDiscovery.byMac()` and `observedRescanInterval` (4 s).
- `ChannelTelemetry.inputClip` (newer platform: flag byte 0 = input clip).
- `CommandStatus.store` (0), `FunctionCode.factoryReset` (16) and
  `PresetCommands.factoryReset()` (not used by an adapter yet).
- `SessionConfig.ackTimeoutMax` (1050 ms) and `ackTimeoutFor()`: the ACK
  wait doubles per attempt (150, 300, 600, 1050 ms, ...) instead of a flat
  150 ms. The other program resends 3 times 1.05 s apart; the emulator took
  ~375 ms to ACK while applying an import.
- `SessionConfig.readAckGrace` (50 ms): an ACK a read request is still owed
  is not taken as the ACK of a datagram sent right after the read.

#### Changed
- Scene store and "clear all names" are sent with status 0 (was 1), as the
  other program does; recall stays status 1, directory read status 2.
- `MonitorConfig.offlineAfter` 3.5 s (was 5 s), the point where the other
  program reported "connection failed". Heartbeat stays at 5 Hz (observed
  141 ms there, documented for comparison).
- `limiterReductionDb`: negative values are active reduction on both
  platforms; a positive value counts as no reduction (newer platform used
  the magnitude before).
- A limiter field is reported as adjusted by the device only after 3
  unchanged write rounds (was 2): a lost write confirmed by a late ACK
  looked like a clamp in the loss harness about once in 60 runs.
- Doc comments with the observed evidence on FIR read-back tolerance (max
  2.98e-8 seen, 1e-6 accepted), import settle (600 ms kept) and recall
  (device pushes a sync on its own ~390 ms after the recall).

### CI: emulator tests on a self-hosted Mac runner

#### Changed
- `.github/workflows/emulator.yml` runs the v118 and the v119 emulator tests
  as two steps on a self-hosted macOS runner (`open-dsp-emulator`). Manual
  dispatch with a `platform` choice; after pushes to `main` that touch the
  engine or the tests only if the repository variable
  `OPEN_DSP_EMULATOR_AUTORUN` is `true`. Never on pull requests.
- `doc/emulator_integration.md`: runner setup; macOS loopback alias
  `127.0.0.30` for the v119 tests was missing.

#### Added
- `tool/emulator_runner/setup_macos.sh`: copies the emulators from a local
  copy of the project documentation to `~/open-dsp-emulator`, builds the
  Python venv, adds persistent loopback aliases and prints the runner
  settings. Nothing of the emulators or firmware enters the repository.
- First run on the Mac runner: `subosito/flutter-action` needs `jq`, which
  macOS lacked. `check_setup.sh` now checks it and runs before the Flutter
  setup; `setup_macos.sh` installs it with Homebrew.
- Second run: all 22 emulator tests passed on the Mac, but the job then
  timed out uploading the 2 GB Flutter SDK to the GitHub cache. The
  emulator job no longer uses `actions/cache`; the SDK stays in the runner's
  local tool cache.
- `tool/emulator_runner/check_setup.sh`: fails the job on a missing folder,
  firmware, Python package or loopback alias instead of skipping every test;
  points `/tmp/emu` at the v118 emulator, which reads a file from that fixed
  path.

### Milestone 9: newer-platform (v119) adapter

#### Added
- `V119Adapter` replaces the M4 stub. Same function codes and payloads as
  v118 (dispatch on header byte 1, peak hold/decay/threshold 40/41/42),
  verified by read-back like v118: limiter writes, limiter check and
  rewrite after import and recall (the platform uses a software safeload
  too; `KnownIssue.peakSafeloadTimingOpen`), preset import/export, recall,
  state edits, FIR, scenes, peak threshold refresh.
- `PresetV119`: the 2687-byte state (v118 layout + 4 noise gate thresholds
  + 451 reserved bytes), validation, the fields the firmware does not take
  from an import (rotary lock, scene name, priorities, gain fields, limiter
  max values; `KnownIssue.importIgnoresFields`), and the V1.1.9 conversion
  of v118 files (-70 dB thresholds, 451 zero bytes). `V118Conversion`
  chooses whether the firmware converts a v118 file itself (default, like
  V1.1.9: emulator changed input volumes 0 dB -> -18 dB, reported, not
  compared) or the values are taken literally.
- `Packetisation.v119` (count = ceil(n/450), lastLen 450 on exact
  multiples); the v119 adapter switches its session to it.
- `DeviceParameter.noiseGateThreshold` (code 87, signed dB, -100..0) as a
  verified single command, decoded from change notices too.
- `ChannelLimits.newerPlatform`: emulator ranges (RMS release 2-32, peak
  hold 1-2000, peak decay 20-4000) refused before sending, because the
  firmware ACKs out-of-range values and ignores them.
- v119 output mode: single command 49 with read-back; other fields the
  device changed with it (70 V: output high-pass slot 0 to 100 Hz) are
  listed in `DeviceApplyReport.notes`. FIR remove uses the reset request
  (status 6).
- Emulator integration tests for v119 (`test/integration/emulator_v119_test.dart`,
  bridge `tool/emulator_bridge/run_bridge_v119.py`), skipped without
  `OPEN_DSP_V119_EMULATOR_DIR`. The simulated amp has a newer-platform mode.

#### Changed
- The v118 adapter's logic moved into `StateImageAdapter`, shared by both
  adapters; `V118AdapterConfig` is now `AdapterConfig` (alias kept).
- `PlatformAdapters.forDevice` takes `v119Config` instead of
  `allowUnverifiedV119Writes`.
- Sync reads and `SdImageV118` accept the 2687-byte state (the view reads
  the shared first 2232 bytes), so group EQ and parameter writes work on
  both platforms.

#### Removed
- The M4 stub's assumptions (dispatch `rxbyte >> 4`, "no safeload",
  "~2016-byte state") and its ACK-only threshold writes.

### Milestone 8: FIR, preset files with FIR, scene directory

#### Added
- `FirFilter`: one output's FIR (32-byte name + 512 float32 taps, 2080
  bytes), unit impulse ("---") as the factory state, tap comparison with
  tolerance 1e-6. Taps must be finite and inside -128 .. < 128: the v118
  emulator stores 8.24 fixed point and wraps larger values (200.0 read back
  as -56.0).
- `FirCoefficientParser`: plain-text coefficient files (comma, semicolon,
  tab, space or newline separated; `#`, `;`, `%`, `//` comments), at most
  512 values, shorter files zero padded and reported, bad values refused
  with the line number.
- `FirCommands` (functions 43 / 44) and `PlatformAdapter.readFir`,
  `loadFir`, `removeFir`: load with read-back and up to 3 attempts; the
  output is muted for the transfer by default and the previous mute state is
  restored and read back. On v118 "remove" loads the unit impulse
  (workaround: the v118 emulator ignores the reset request, status 6).
- FIR bypass (44) is now a verified single-command parameter
  (`DeviceParameter.firBypass`, 1 = bypassed, factory value).
- `PresetFile`: reads and writes the preset file forms: state only (2232 /
  2687 bytes), state + 4 FIR blocks + "FIR==2080" trailer (vendor V1.1.9
  form, 10568 / 11023 bytes) and the older unnamed 4 x 2048 form.
  `importPreset` takes all forms and applies the FIR blocks only with
  `applyFir`; `exportPresetFile` reads state and FIRs.
- `SceneDirectory` and `PlatformAdapter.readSceneDirectory`: 24 slots of
  32-byte names on v118 ("Null" = empty), read with function 59, status 2,
  operation 0.

#### Changed
- `savePreset` is now verified by reading the slot directory back.
- `recallPreset` reads the directory first and refuses empty slots without
  sending anything (`allowEmptySlot` overrides).
- `deletePreset` is replaced by `clearPresetNames`: in the v118 emulator
  operation 3 resets the names of **all** slots, whatever slot is given, and
  keeps the slot data. No single-slot delete was found.
- Directory reads always send the full 34-byte body: with an empty body the
  emulator reused the previous request's bytes.
- v118 adapter refuses files with the newer platform's 2687-byte state.

#### Evidence
- v118 emulator (new integration tests): FIR load + read-back (max error
  about 3e-8), FIR bypass write, remove via unit impulse, directory read,
  save, clear names, empty-slot refusal. Simulated amp (15 % loss, jitter):
  FIR loads, mute restore, retries on a wrong read-back, export/import with
  FIR, scene operations. Nothing was run on hardware.

### Milestone 7: parameter model, remaining commands, change detection

#### Added
- `DeviceParameter`: typed model of every value in the 2232-byte state
  image (volume, mute, delay and filter bypass per input/output, matrix
  gain/mute, polarity, noise gate, load, output mode, FIR bypass, source,
  gain matching, priority chain, names, filter bands, limiter fields,
  standby, rotary lock, bridge, scene name) with storage location, decoding,
  write path (`singleCommand` / `stateImport` / `readOnly`) and evidence
  (`provenEmulator` / `documented` / `derived`). Comparison is byte-exact.
- `ParameterCommands`: encoders for volume (9), mute (10), matrix cell (12,
  gain + mute in one command), delay (14), standby (15), polarity (18,
  outputs only), channel filter bypass (36), noise gate (69), load (72) and
  the newer platform's noise gate threshold (87, not sent by the v118
  adapter). Bodies and headers match the v118 emulator sweep; every value is
  checked against `ChannelLimits` (placeholder ranges) before encoding.
- `PresetCommands.save` / `delete` (59, operations 1 and 3) and
  `PlatformAdapter.savePreset` / `deletePreset`: acknowledged only, reported
  as not verified until the slot directory can be read back.
- `PlatformAdapter.editState`: read the state, edit a copy, import it with
  verification and limiter check. Workaround for values without a
  documented single command (source, priorities, gain matching, names,
  rotary lock, bridge, scene name). The v118 output mode change now uses
  the same path. Not available on the newer platform yet.
- `ParameterStore`: per-parameter sync state (`unknown`, `confirmed`,
  `sending`, `deviating`, `unverified`, `changedOnDevice` with a 3 s
  highlight), device value and pending target; stream of `ExternalChange`s.
- `ParameterController`: verified writes (one session transaction for
  single commands, `editState` for the rest; active peak limiters marked
  unverified after an import), changes made outside the app detected on
  every full read (also the read inside an own write), idle re-read
  (10 s placeholder), change notices of the newer platform decoded into
  parameters and confirmed by a re-read, re-read after another
  controller's import notice. A device-side change is never written back
  on its own.
- `ChannelLimits`: placeholder ranges for gain matching, priority
  threshold and noise gate threshold; ASCII check for names.

#### Notes
- Proven against simulated amps (8 amps, 15 % loss, jitter, 10 seeds) and
  the emulator's recorded command sweep, not against hardware. Meaning of
  the matrix mute byte, the source codes, the priority threshold unit, the
  rotary lock and bridge bytes is derived and listed as open. Change
  notices are known from static analysis only.

### Milestone 6: discovery, heartbeat and device state

#### Added
- `DeviceDiscovery`: discovery broadcast (function 0, configurable broadcast
  addresses) plus manual IPv4 addresses probed by unicast; a registry of
  every device that answered and every manual IP (silent ones stay listed as
  "no answer"). `scan()` repeats the probe because the device does not ACK
  discovery. `DiscoveryInfo` decodes the 79-byte reply: name (parsed into
  `DeviceIdentity`), a model text and 15 raw bytes of unknown meaning.
- `HeartbeatParser`: 92-byte heartbeat (and the 88-byte variant) for both
  platforms: temperatures (4 + supply), output voltage and current, status
  code, signal level, limiter value and signal flag per channel; NaN/Inf
  become null. Load estimate V/A only above 0.1 A.
- `ChannelStatus`: per-platform mapping of status codes as in UI spec 7.3
  (older platform: code 3 = open-load hint, 4 = short; newer platform:
  warning / overload, plus power error, over temperature, limiting, sleep).
  Codes a platform is not documented to send become `Status n`.
- `TelemetryFields`: evidence per field and platform. Temperature unit,
  voltage/current accuracy, signal level tap point and (newer platform)
  limiter sign and flag meaning are marked unconfirmed in the model.
- `DeviceMonitor`: heartbeat loop (5 Hz placeholder, one heartbeat queued
  at most, runs as a normal session job so it never interleaves with writes
  or an import) and an observable `DeviceState` stream: connecting / online /
  offline (no datagram for 5 s), telemetry fresh / stale (> 1 s), own lock
  and the newer platform's import notice from another controller (static
  analysis only), active jobs, reported errors and parameter counts, worst
  channel severity, and the overall `DeviceHealth` in the spec's priority
  order. Unsolicited frames are passed on as `DeviceNotice` for milestone 7.
- Sessions: generic `readFrame` for read requests; frames that complete
  while another read waits are passed on instead of dropped; count of
  received datagrams as sign of life.
- Tests against simulated amps (8 amps, 15 % loss, several seeds): discovery,
  stale/offline/back-online, locks, verified writes converging with the
  heartbeat running, notices. Emulator tests (v118): discovery by manual IP
  and parsed heartbeat. Proves the engine against simulation and emulation
  only; poll rate, thresholds and all units still need a real amplifier.

### CI: fewer paid minutes

#### Changed
- Pull requests run only analyze + tests on Linux. The macOS/iOS and Windows
  builds run after a merge to `main` or when started by hand
  (`workflow_dispatch`).
- macOS and iOS are built in one job on one runner instead of two.
- Changes that only touch `doc/`, Markdown files, `LICENSE` or `NOTICE` do
  not start CI.
- Job time limits (20 min test, 30 min builds) so a hung build cannot burn
  minutes. Older runs on the same branch are still cancelled by newer ones.
- The manual emulator workflow is unchanged.

### Documentation: UI specification

#### Added
- `doc/ui-spec.md`: UI specification (information architecture, screens,
  sync and state model, status codes for both platforms, dangerous actions,
  colour/typography tokens, accessibility, testability) and a proposed
  milestone plan. Reviewed against the protocol documentation and corrects an
  earlier external draft (slot numbering, filter types, per-channel output
  mode, dynamic EQ structure, group PEQ, colours). Includes the newer-platform
  emulator results on value ranges, FIR bypass default and fields the
  firmware does not take from imported files. No code changes.

### License: proprietary

#### Changed
- Relicensed from MIT to a proprietary "All rights reserved" license
  (`LICENSE`). Copyright holder: Marvin Luca Hannas.
- README license section, `pubspec.yaml` (`publish_to: 'none'` kept and
  commented as required) and the copyright strings of the macOS and Windows
  runners updated to the same holder.

#### Added
- `NOTICE`: third-party dependencies and their licenses (BSD-3-Clause, MIT,
  Apache-2.0), which still apply, and the obligation to show their license
  texts in the released app.

### Milestone 5: emulator integration tests

#### Added
- Optional integration tests (`test/integration/`, tag `emulator`) that run
  the engine over real UDP sockets against an **emulated** v118 amplifier:
  discovery, sync read + codec roundtrip, the concurrent group EQ / high-pass
  scenario on 4 amps (with and without 15 % loss), a limiter write and a
  preset import through `V118Adapter`. Skipped unless
  `OPEN_DSP_EMULATOR_DIR` is set. They prove the engine against the emulated
  firmware's protocol handling, not against real hardware.
- `tool/emulator_bridge/run_bridge.py`: exposes emulated amps on loopback
  addresses (one IP per amp, device port 45455), with optional loss. Imports
  the emulator from a local directory; no emulator code, firmware or
  snapshot is in the repository.
- `.github/workflows/emulator.yml`: manual dispatch only, on a self-hosted
  runner labelled `open-dsp-emulator`. Fails instead of skipping when the
  emulator is not configured.
- `doc/emulator_integration.md`: setup, environment variables, what the tests
  show and what not.

#### Changed
- ACK handling: the emulated device answers every datagram with the same
  fixed 10-byte ACK, which does not echo the datagram. The session used to
  accept only echoing ACKs, so against the emulator every write timed out
  and a multi-packet import broke off after its first packet. The session
  now accepts any ACK from the device for the one datagram in flight
  (`isDeviceAck`) and still confirms every write by read-back. New counter
  `SessionStats.acksEchoed`. The simulated amp in `test/support/` now sends
  the fixed ACK as well; the sync harness still converges 25/25 seeds.
- A sync read keeps the reply datagrams it already has across repeated
  requests within the same read, so a lost reply datagram can be filled in
  by the next reply. The frame checksum still has to match.

- Preset validation accepts a stored Q = 0 on **disabled** high-pass /
  low-pass slots. The emulated device state has exactly that, and refusing
  it made the device's own state impossible to import back (blocking the
  v118 output mode change and the restore after an erased slot). Q > 0 stays
  required for enabled slots, for all PEQ slots and for single-band writes.

### Milestone 4: platform adapters

#### Added
- `DeviceIdentity`: parses the device name (gain class, inputs / link /
  outputs, flow letter, platform digits, firmware digits). Platform `005` is
  v118, `106` is v119. Reports issues by severity: unknown platform, other
  flow or a malformed name block control; a gain class outside the
  documented range, firmware digits that do not match the platform, or a
  class that differs from the user's expected model are warnings, because a
  wrong class makes every limiter voltage wrong.
- `PlatformAdapter` interface and `PlatformAdapters.forDevice`. Unknown
  platforms get no adapter and nothing is sent to them.
- `LimiterCommands` (codes 37-42, 46, 47) and `PresetCommands.recall` (59),
  checked with `ChannelLimits` before encoding. Ranges are still app-side
  placeholders.
- `V118Adapter`, with workarounds (mitigations, not fixes) for documented
  firmware behaviour:
  - Limiter writes only send changed fields, verify by read-back, and report
    a value the device keeps differently (for example a clamped threshold)
    instead of resending it forever.
  - Limiter read-back after preset import, preset recall and on demand
    (power-up): stored values that differ from the expected ones are written
    again with single commands and verified, also after an import that
    failed.
  - Recall of an erased preset slot (0xFF data) is detected and, by default,
    the previous state is imported again. Never reported as success.
  - Output mode (Low-Z / 70 V / 100 V) is changed through a full import of
    the device state, never through the single command; a device state with
    invalid values is not re-imported.
  - Peak threshold race: the read-back cannot see it, and re-sending the
    threshold carries the same risk, so the adapter does not claim to check
    it. Every active peak limiter the firmware wrote is reported as
    "live state unverified". `refreshPeakThreshold` re-writes the threshold
    of one channel (a slightly lower value first, then the stored one) for a
    channel the user measured as stuck, without reloading all four.
- `V119Adapter` as a marked stub: identity and known issues only. Preset
  import and recall, read-back, output mode and limiter fields other than the
  thresholds throw `UnsupportedError` until the v119 state layout is
  confirmed. Threshold writes can be enabled explicitly; they are only
  acknowledged and reported as unverified.
- `PresetImporter.prepare` and `importWithin`, so an adapter can run an
  import and its follow-up checks in one locked job.
- Simulated amp: limiter commands with clamping, preset slots with erased
  slot behaviour, output mode command counter, and a hidden per-channel
  "live" peak threshold that the state image does not show.
- Tests: name parsing, limiter encoders, and an adapter harness (8 simulated
  amps, 15 % loss, jitter) for limiter writes, import, recall, erased slot,
  output mode and the peak refresh. They prove the adapter against our
  simulation only, not real hardware.

#### Not covered yet
- Peak overshoot (both platforms) is calibration inside the firmware; no
  control-side mitigation. Expected voltages per class belong to the UI
  milestone.
- Whether the race exists on real hardware, and how often, needs the
  documented measurement (recall a preset 20 times, measure each output).
- v119 state layout and payloads.

### Milestone 3: v118 preset codec and verified import

#### Added
- `PresetV118`: typed model of the 2232-byte v118 `.sd` preset (head, four
  515-byte channel blocks, tail). Fields with undocumented meaning are kept
  as raw values so nothing is lost.
- `PresetV118Codec`: reads and writes the image (little-endian, packed).
  Decoding and re-encoding gives identical bytes for every image without NaN
  floats. Disabled filters are stored as `-type - 1`. Values that do not fit
  their storage type are refused instead of truncated. `fieldAt` names the
  field behind any byte offset.
- `PresetValidator`: checks a whole preset with the milestone 2 rules
  (filters including disabled ones, channel limits, finite floats) and lists
  every problem with its field path. Ranges are still app-side placeholders.
- `PresetImporter`: workaround for the documented import interruption, not a
  fix. Validates first, holds the device queue for the whole import
  (`DeviceSession.enqueueExclusive`, visible as `lockedBy`), checks flow
  letter and platform against the device, then verifies with a full sync read
  (device name excluded) and imports again on mismatch. Reports the fields
  that still differ.
- Simulated amp: takes sync imports and models the documented interruption
  (another command after import datagram 1 drops both, still ACKed).
- Tests: roundtrip and per-byte coverage, documented offsets, validation, and
  an import harness (8 simulated amps, 15 % loss, EQ changes queued during the
  import) with a negative control. Proves the engine against our simulation
  only; the import is not yet tested on hardware.

#### Not covered yet
- Limiter read-back after an import (v118 safeload race) belongs to the v118
  platform adapter (milestone 4).
- The v119 preset layout is not known exactly and is not supported.

### Milestone 2: protocol vectors and value validation

#### Added
- Byte-exact protocol vectors (`test/vectors/protocol_v118.json`, 72 frames,
  7 corrupted frames, 26 filter commands) and `protocol_vectors_test.dart`.
  Covers every split boundary (450-byte frame, empty third datagram, full
  2232-byte sync image), ACKs, header fields including negative link masks,
  and reassembly in order and reversed. The vectors prove parity with the
  project's Python reference script, not real hardware behaviour.
- `tool/protocol_vectors/generate.py` to regenerate the vectors from the
  reference script (kept outside the repository).
- `FilterCommands` encoders for codes 30-34, used by the group EQ planner.
  They refuse NaN/Inf, float32 overflow, slots outside 0-9 and type bytes
  that do not fit, even if the caller skipped validation.
- `ChannelLimits`: checks for channel index, volume, matrix gain, delay, RMS
  and peak limiter (attack, release, hold, decay, threshold, optional class
  maximum) and load. All ranges are app-side placeholders and say so.

#### Changed
- `FilterLimits`: hard rules now always apply, even with wider custom limits
  (finite values, Q > 0, 0 < freq <= 24 kHz). Filter type limited to the 11
  documented codes (0-10) instead of 0-127. New `validateBand` checks complete
  bands, including disabled ones.

#### Documented differences from the reference receiver
- Empty-body frames (13 bytes) are accepted; the reference rejects them.
- A 450-byte frame announcing two datagrams is completed after one; the
  reference never completes it.

### Milestone 1: core engine and sync harness

#### Added
- Flutter project for macOS, Windows and iOS/iPadOS (org `com.mlhaudio`), with
  a placeholder app shell. macOS entitlements allow UDP network access.
- `lib/core/` protocol framing and checksum, byte-compatible with the
  documented v118 sender; reassembly that tolerates reordering.
- Per-device sessions: own target address, own job queue, one datagram in
  flight, ACK matching, resend to the same device only, client-side monotonic
  sequence numbers.
- Read-back verified transactions: a write counts as done only when the
  read-back matches.
- Validation of filter values (rejects NaN/Inf and out-of-range values) before
  anything is sent. Limits are app-side and still need confirmation on real
  hardware.
- Non-destructive group EQ: writes only changed fields of PEQ slots 1-8 and
  never touches high-pass (slot 0) or low-pass (slot 9).
- Sync harness test: 8 simulated amps, 15 % packet loss, jitter, duplication,
  concurrent group EQ and high-pass changes, plus a negative control. Proves
  the engine against simulated amps only, not real hardware.
- CI: format check, analyze, tests, and debug builds for macOS, iOS and Windows.
- `.gitignore` rules that keep firmware images, snapshots, pickles, captured
  presets and secrets out of the repository.
