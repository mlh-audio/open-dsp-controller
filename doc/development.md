# Development

How the app is built and tested. What it does is in the
[README](../README.md).

The Flutter project is in `app/`: run all `flutter` and `dart` commands there.
This folder (`doc/`), the README and the licence files are at the top.

## Architecture

```
app/lib/
  core/     pure Dart, no Flutter: protocol, sessions, platform adapters,
            parameter model, presets, groups, shows
  app/      app state: AppController, fleet, settings, show library, undo
  demo/     simulated amps on a simulated network (demo mode and tests)
  ui/       Flutter screens, widgets, theme; no I/O in widgets
  l10n/     English and German strings (ARB, generated Dart committed)
```

Key rules of the engine:

- **One session per device.** Each amp has its own job queue, one datagram
  in flight, retries only to that amp. One shared UDP socket routes replies
  by source address.
- **Every write is verified by read-back.** The device's ACK carries no
  sequence number, so it cannot prove which command arrived. A write counts
  as done only when the read-back matches; otherwise it is repeated or
  reported honestly per device.
- **Validation before sending.** NaN, infinity and out-of-range values are
  refused before anything goes on the wire. Value ranges are app-side
  placeholders until confirmed on real devices.
- **Non-destructive group changes.** Group EQ writes only the fields that
  changed and never touches a member's high-pass or low-pass.
- **Platform adapters.** Device-specific behaviour lives behind
  `PlatformAdapter`. Documented firmware behaviour is handled by
  workarounds (mitigations), never described as fixed.

## Device platforms

The app identifies a device by its name block and talks only to platforms
it knows. Unknown platforms get no adapter, and nothing is sent to them.

| Platform | Firmware | Adapter |
|---|---|---|
| Older platform (`005`) | v118 | `V118Adapter` |
| Newer platform (`106`) | v119 | `V119Adapter` |

Protocol and file formats are rebuilt clean-room from the project's own
documentation. No vendor code, names or logos are part of this product.

## Tests

```sh
flutter test                                    # everything that runs on Linux CI
flutter test --update-goldens test/ui/golden    # refresh golden images, review the diff
flutter test integration_test -d macos          # UI flows in the real app window
```

- **Core and sync harness:** 8 simulated amps on a lossy, reordering,
  duplicating virtual network; checks convergence, honest per-device
  results and that group operations never write high-pass or low-pass.
  This proves the engine against simulated amps only, not real hardware.
- **Protocol vectors:** framing and encoders checked byte for byte.
- **UI:** widget, flow and golden tests (dark/light × English/German ×
  desktop/iPad), headless. See [doc/ui-testing.md](ui-testing.md).
- **Pages:** every page is operated by tapping, dragging and holding, and the
  memory of all simulated amps is compared after each step (CI job
  *Page tests*).
- **Firmware emulators (optional):** `flutter test --tags emulator` runs the
  engine over real UDP against emulated v118 and v119 firmware. The
  emulators and firmware images are not in this repository. In CI they run
  only on a self-hosted Mac runner, by manual dispatch (automatic runs after
  pushes to `main` only if switched on). See
  [doc/emulator_integration.md](emulator_integration.md).

## README pictures

The pictures in [screenshots/](screenshots/) come from the demo show, drawn
by the real app code at double resolution. After a UI change that shows in
the README, make them again on Linux and look at them before committing:

```sh
flutter test tool/screenshots/readme_screenshots_test.dart
```

The normal test run does not include this file and compares nothing with
these pictures.

## CI

The regular CI jobs run on GitHub-hosted runners: *Analyze + test* and
*Page tests* on Linux and the Windows, iOS and macOS builds, for pull
requests, on manual dispatch and on pushes to `main` that touch app or
platform files. For `main` the iOS and macOS builds run on a self-hosted Mac,
because hosted Macs are often not available; pull requests never run there.
On request that Mac also runs the UI tests in the real macOS window and the
emulator workflow (the firmware stays there; see
[doc/emulator_integration.md](emulator_integration.md)).

## Repository rules

- Clean-room: no decompiled vendor code, no vendor names or logos, no
  calibration constants that are not needed.
- Never commit firmware images, emulator snapshots, memory dumps, Python
  pickles or credentials. `.gitignore` blocks the usual file types.
- One small PR per milestone, each with an entry in [CHANGELOG.md](CHANGELOG.md).
