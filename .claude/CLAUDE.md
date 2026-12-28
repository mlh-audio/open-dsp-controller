# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Flutter app (macOS, iPadOS, Windows) that controls networked 4-channel DSP
power amplifiers over UDP. Pre-release, commercial and closed source, but
**the repository is public**: everything committed is visible for good.

## Hard rules

- **Clean-room.** No decompiled or copied vendor code, and no manufacturer or
  model names or logos anywhere: code, tests, docs, commit messages, PRs. Say
  "older platform (v118)" and "newer platform (v119)". No device calibration
  constants the app does not need.
- **Never commit** firmware images, emulators, snapshots, memory dumps,
  pickles, captured `.sd` presets or credentials. `.gitignore` blocks the
  usual types; do not work around it.
- **Wording.** The app works around firmware quirks. Call that a "workaround"
  or "mitigation", never a "fix" of the firmware.
- **Honest claims.** Nothing has run against real hardware. Tests prove the
  app against simulated amps and firmware emulators only. Value ranges are
  app-side placeholders; do not present them as device facts.
- **Language.** Code, comments, commits, PRs and docs in English. UI texts in
  English and German.
- **Pull requests.** One small PR per step, each with an entry at the top of
  `doc/CHANGELOG.md` under `[Unreleased]`. UI changes show before/after images.
  Merge only with the owner's approval. Never delete branches.
- Version tags start with `v0.1.0`; milestones get none.

## Commands

The Flutter project is in `app/`: run every command there. Paths in this file
are relative to `app/`, except `doc/`, `.github/` and `.gitignore`, which are at
the top of the repository.

The Flutter version is pinned as `FLUTTER_VERSION` in
`.github/workflows/ci.yml`; another version changes formatting and goldens.

```sh
cd app
flutter pub get
flutter run -d macos                    # or -d windows; "Open demo show" needs no amp

# What the CI job "Analyze + test" checks
dart format --output=none --set-exit-if-changed lib test
flutter analyze                         # must report no issues
flutter test --exclude-tags pages

# Smaller runs
flutter test test/core                  # engine only
flutter test test/ui/widgets/eq_test.dart
flutter test test/ui/widgets/eq_test.dart --name 'part of the test name'
flutter test --exclude-tags golden      # without the slow golden pictures
flutter test test/ui/e2e                # every page operated (CI job "Page tests")

flutter gen-l10n                        # after editing lib/l10n/*.arb; commit the output
flutter test --update-goldens test/ui/golden   # after an intended UI change; review the PNGs
```

Goldens are made and compared on Linux (that is what CI runs); do not
regenerate them on macOS or Windows. Emulator tests (`--tags emulator`) skip
themselves unless the emulators are installed locally, see
`doc/emulator_integration.md`.

CI ignores changes that touch only `doc/**` or `*.md`. Self-hosted runners
must never run on `pull_request` events, because the repository is public.

## Architecture

Dependencies point one way: `ui` → `app` → `core`. `core` never imports the
other folders.

**`lib/core/`** is pure Dart without Flutter. A write travels
`ParameterController` → `PlatformAdapter` → `DeviceSession` → transport:

- `session/`: one `DeviceSession` per amp with its own job queue and one
  datagram in flight. The device's ACK carries no sequence number, so an ACK
  never counts as success: **a write is done only when the read-back
  matches**. Keep this for every new command, and report honestly when
  something cannot be verified (for example the v118 peak threshold).
- `platform/`: everything that differs between v118 and v119 lives behind
  `PlatformAdapter`, on the shared base `StateImageAdapter`. Known device
  quirks are listed in `KnownIssue`. Do not branch on the platform elsewhere.
- `device/`, `model/`: `DeviceParameter` describes every parameter, how it is
  written and how well it is proven. A parameter without a single command is
  written by a verified import of the full state (`editState`), which locks
  the amp for about a second.
- `model/validation.dart`: NaN, infinity and out-of-range values are refused
  before anything is sent.
- `group/`, `show/`: group EQ writes only changed fields and never a member's
  high-pass or low-pass. A show file is the offline copy of all amps, groups
  and scenes (`doc/show-file-format.md`).
- `problem/`: errors carry a `ProblemCode`. The user-facing text belongs in
  `lib/ui/problem_texts.dart`, not in the core.

**`lib/app/`** holds the state as `ChangeNotifier`s. `AppController` is the
root: it owns the open show, undo, settings, the problem list and the
sub-controllers (groups, scenes, EQ, show sync). `Fleet` holds the open amps.
Heartbeat values (5 per second per amp) notify only
`FleetDevice.telemetryListenable`, so live values must listen there and not to
the fleet; otherwise the whole screen repaints.

**`lib/ui/`** renders controllers and does no I/O. Colours come from
`theme/tokens.dart`, text styles from `theme/app_theme.dart`.

**`lib/demo/`** (`SimulatedAmp`, `SimNetwork`, `DemoFleet`) is both the
in-app demo mode and the fixture for nearly all tests. A new device function
needs support there too.

## UI rules

- Every control a test touches gets a key in `lib/ui/keys.dart`. Tests find
  controls by key, never by text.
- Every visible string is in both `app_en.arb` and `app_de.arb`.
  `glossary_test.dart` enforces the agreed terms.
- State is shown by glyph, colour and text, never by colour alone.
- Changes are sent at once and confirmed by read-back; there is no Save
  button per page.
- Guard by risk: small reversible changes rely on undo; making a whole amp
  suddenly loud or silent needs a 2 s hold; possible speaker damage needs a
  red 2 s hold and one sentence on the consequence. Mute all is a 1 s hold.
- In tests use `testApp` from `test/ui/support/app_harness.dart` and
  `h.settle(duration)`. `pumpAndSettle` never returns because the demo polls
  every 200 ms, and awaiting a fleet call directly hangs on the fake clock.

More on UI tests: `doc/ui-testing.md`. Where documents differ,
`doc/ui-design-addendum.md` wins over `doc/ui-spec.md`, and the current code
wins over both for colours and layout (design v4).
