# UI testing

Every screen of the app is tested automatically with Flutter's own tools
(UI spec section 15). All of it runs headless in the Linux CI job
(`flutter test`); nothing needs a device, a network or an amplifier.

## Layers

| Folder | What | Runs |
|---|---|---|
| `app/test/ui/widgets/` | One file per screen or widget: states, ranges, semantics, keys | CI |
| `app/test/ui/flows/` | User flows across screens against the demo fleet (`flows.dart`) | CI |
| `app/test/ui/e2e/` | Every page operated by hand gestures, compared with the memory of all amps; a crawler that taps everything | CI, job "Page tests" |
| `app/test/ui/golden/` | Pictures: dark/light × English/German × desktop/iPad | CI |
| `app/integration_test/` | The same flows in the real app window | Self-hosted Mac on request (CI > Run workflow > mac_ui_tests), by hand on Windows/iPad |

`app/integration_test/` cannot run on the Linux runner (the app has no Linux
target). It reuses `app/test/ui/flows/flows.dart`, so the flows that run there
are the ones CI already runs headless. The "macOS UI tests" job runs them on
the self-hosted Mac with the `open-dsp-ui` label, only when asked (Actions >
CI > Run workflow, tick `mac_ui_tests`); on GitHub-hosted Intel Macs the test
app did not start (Dec 2026). By hand on a Mac:
`flutter test integration_test -d macos`.

## Rules for new UI code

1. **Controllers in, no I/O in widgets.** A widget gets its state from an
   injected controller (`AppController`, `Fleet`, later parameter
   controllers). No widget opens a socket or starts a timer.
2. **Stable keys.** Every control that a test or a user flow touches gets a
   key from `app/lib/ui/keys.dart` (`AppKeys`). Tests find controls only by key,
   never by text, so they work in both languages.
3. **Semantics.** Every control has a label: name + value + unit + state
   (for example `Volume, −3,5 dB, deviating`). Meters are not announced
   live.
4. **Strings in ARB.** Every visible word comes from `app/lib/l10n/app_en.arb`
   and `app_de.arb` (`flutter gen-l10n`; the generated Dart files are
   committed). `l10n_test.dart` checks that German has every key.
5. **Demo fleet as fixture.** `DemoFleet` (simulated amps on a simulated
   network) produces every device state of section 7; tests pick a
   `DemoScenario` and check the result. The same scenarios are the demo
   mode of the app.
6. **Deterministic time.** The harness (`app/test/ui/support/app_harness.dart`)
   gives the fleet the test's fake clock. The demo polls every 200 ms, so
   the tree never settles: use `h.settle(duration)`, not `pumpAndSettle`.
   Every test ends with `h.dispose()` (the `testApp` wrapper does this).
   Do not `await` a fleet call (`refresh`, `setOutputMute`, `muteAll`,
   `restoreMutes`) directly in a test: on the fake clock it only completes
   while time is pumped. Start it, `h.settle(...)`, then await the future.
7. **Theme objects are built once.** `OpenDspApp` keeps one light and one
   dark `ThemeData`. A theme built per rebuild is never identical, so
   `AnimatedTheme` lerps on every notify and the tests get five times
   slower.
8. **Goldens.** Add a golden for each new screen in all eight variants.
   After an intended visual change run
   `flutter test --update-goldens test/ui/golden` and review the PNG diff in
   the pull request. The goldens load the bundled fonts
   (`app/test/ui/golden/flutter_test_config.dart`).

## Page tests against the amps' memory (`app/test/ui/e2e/`)

The scenarios tap, drag, hold and type on the real pages. Each step goes
through `Stage.writes` (`stage.dart`): it reads the memory of **all** amps
before and after and compares **every** parameter. The step fails when the
operated value is wrong, when anything else changed (another field, channel or
amp), or when the app does not show the value as confirmed. Then it undoes and
redoes the step with the buttons and compares the memory again.

- `channel_pages.dart`: source, channel bar, crossover, PEQ, matrix, gate,
  limiter, output, dynamic EQ, amp page; on both platforms.
- `show_pages.dart`, `dialogs.dart`: overview, groups, live page, mute all,
  scenes, band conflicts, paste, speaker preset, EQ as FIR.
- `crawler.dart`: taps every control that has a key on every page, then every
  control of the dialog or menu that opened. It looks for exceptions, layout
  overflows and pages that cannot be reached any more, not for right values.

The same page scenarios run on emulated amps over real UDP:
`app/test/integration/e2e/pages_emulator_test.dart` (tag `emulator`, see
`emulator_integration.md`).

These tests are slow (tag `pages`, a CI job of their own). Without them:
`flutter test --exclude-tags pages`.

A new control needs a step in these scenarios. The crawler finds it by itself.

## Shows and the start screen

`testApp(..., mode: null)` starts on the start screen; `mode: AppMode.live`
starts a new live show, the default `AppMode.demo` the demo show. Pass
`library: () => MemoryShowLibrary()` to inspect saves (`saves`,
`entries()`, `load()`). Each live fleet gets its own socket on the shared
`SimNetwork`, so closing and reopening a show reaches the same amps.

## Live mode on a simulated network

`discoveryNetwork()` in `app/test/ui/support/app_harness.dart` builds a
`SimNetwork` with three amps (normal; fault + other vendor code + IP problem;
no MAC). Pass it as `liveNetwork:` to `testApp` or `AppHarness.pump` to test
the discovery list and opening amps in live mode without a real network.
Simulated amps record every write in `applied`; an empty list proves that
connecting and watching only read.

## What the tests prove

They prove the UI against the app's own simulated amp, which is written
from the protocol documentation. They do not prove behaviour on real
hardware (see the open points in `ui-spec.md` section 16).
