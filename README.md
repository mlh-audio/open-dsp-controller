# Open DSP Controller

Controller app for networked DSP power amplifiers, built with Flutter for
**macOS, iPadOS and Windows**. It finds amplifiers on the local network,
shows their state live and changes EQ, crossover, limiter, routing, scenes
and presets on one amp or on groups of amps.

This is a **commercial, closed-source product** for professional (B2B)
users. "Open DSP Controller" is a working title. The source code is
proprietary, see [License](#license).

> Nothing in this repository has been run against real amplifier hardware
> yet. All tests run against simulated amps and firmware emulators.

## Status

Pre-release. Version tags start with the first runnable release (`v0.1.0`).
Until then [CHANGELOG.md](CHANGELOG.md) is grouped by milestone.

| Track | Done | In progress / next |
|---|---|---|
| Core engine | M1–M11: framing, per-device sessions, read-back verified writes, validation, presets, platform adapters, emulator tests, discovery and heartbeat, parameter model, FIR and scenes, v119 adapter, show file, newer-platform device functions | — |
| UI | U1–U8: shell, fleet overview, channel workspace, design language, EQ and FIR, dynamics/output/Amp page, groups and live page, show scenes, show files and offline mode, network setup; tools (channel copy/paste, crossover view, power class and bridge display, speaker presets) | design update (page by page), then polish pass |
| Performance | P1 write coalescing and urgent mute, P2 repaint only changed live values | — |
| Error handling | F1a error codes in the core, F1b problems at the spot, help pages, diagnostics | F2 crash reporting before beta |
| Tests | E2E part 1: every app function against simulated amps and the v118/v119 emulators | E2E part 2 (screen flows) after the design update |

## Architecture

```
lib/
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

## Supported device platforms

The app identifies a device by its name block and talks only to platforms
it knows. Unknown platforms get no adapter, and nothing is sent to them.

| Platform | Firmware | Adapter |
|---|---|---|
| Older platform (`005`) | v118 | `V118Adapter` |
| Newer platform (`106`) | v119 | `V119Adapter` (adds noise gate thresholds) |

Protocol and file formats are rebuilt clean-room from the project's own
documentation. No vendor code, names or logos are part of this product.

## Build and run

Requirements: the Flutter version pinned in
[`.github/workflows/ci.yml`](.github/workflows/ci.yml) (`FLUTTER_VERSION`),
Xcode for macOS/iPadOS, Visual Studio with the C++ desktop workload for
Windows.

```sh
flutter pub get
flutter run -d macos      # or: -d windows, or an iPad device id
```

**Demo mode:** on the start screen choose *Open demo show*. It runs a fleet
of simulated amps inside the app, so every screen can be used without
hardware. The demo show is never saved.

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
  desktop/iPad), headless. See [doc/ui-testing.md](doc/ui-testing.md).
- **Firmware emulators (optional):** `flutter test --tags emulator` runs the
  engine over real UDP against emulated v118 and v119 firmware. The
  emulators and firmware images are not in this repository. In CI they run
  only on a self-hosted Mac runner, by manual dispatch (automatic runs after
  pushes to `main` only if switched on). See
  [doc/emulator_integration.md](doc/emulator_integration.md).

## CI

The regular CI jobs run on GitHub-hosted runners: *Analyze + test* and *Page tests* on Linux
and the Windows, iOS and macOS builds, for pull requests, on manual dispatch
and on pushes to `main` that touch app or platform files. A self-hosted Mac
is used only on request: the UI tests in the real macOS window and the
emulator workflow (the firmware stays there; see
[doc/emulator_integration.md](doc/emulator_integration.md)).

## Documentation

| Document | Content |
|---|---|
| [doc/ui-spec.md](doc/ui-spec.md) | UI specification and milestone plan |
| [doc/ui-design-addendum.md](doc/ui-design-addendum.md) | Design language, shell, live page, scenes ([doc/design/](doc/design/) has the mockups) |
| [doc/ui-testing.md](doc/ui-testing.md) | How the UI is tested and rules for new UI code |
| [doc/show-file-format.md](doc/show-file-format.md) | Show file format v1 |
| [doc/app-e2e-test.md](doc/app-e2e-test.md) | App end-to-end test: coverage and findings |
| [doc/emulator_integration.md](doc/emulator_integration.md) | Emulator tests and the Mac runner |
| [CLAUDE.md](CLAUDE.md) | Rules, commands and architecture for work with Claude Code |
| [CHANGELOG.md](CHANGELOG.md) | Changes per milestone; every milestone PR adds an entry |

## Repository rules

- Clean-room: no decompiled vendor code, no vendor names or logos, no
  calibration constants that are not needed.
- Never commit firmware images, emulator snapshots, memory dumps, Python
  pickles or credentials. `.gitignore` blocks the usual file types.
- One small PR per milestone, each with a CHANGELOG entry.

## License

Proprietary. Copyright (c) 2026 Marvin Luca Hannas. All rights reserved.
No use, copying or distribution without written permission, see
[LICENSE](LICENSE). Third-party dependencies keep their own open-source
licenses, see [NOTICE](NOTICE); the app lists them on its About screen.
