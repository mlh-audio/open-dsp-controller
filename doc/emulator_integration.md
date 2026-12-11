# Integration tests against the v118 emulator

These tests run our control engine over real UDP sockets against an
**emulated** v118 amplifier. They are optional, skipped by default, and need
files that are not, and must never be, part of this repository.

## What this shows, and what not

The emulator executes the amplifier firmware on a CPU emulator. The network
chip, the EEPROM and the DSP are software models written from the project's
analysis. So a passing run shows that our framing, ACK handling, sync read,
verified writes, group EQ and preset import work against the **emulated
firmware's protocol handling**.

It does not show:

- behaviour of real hardware (analog output, real network timing, power
  cycles),
- audio processing in the DSP (the model only records DSP writes),
- the v118 peak-threshold race (it is inside the DSP and invisible to any
  read-back; see milestone 4).

## What you need locally

| What | Where it comes from |
|---|---|
| Emulator directory (Python modules, boot snapshot, memory image) | Project documentation, installed with its own `setup.sh` (default `/tmp/emu`) |
| Firmware image the emulator executes | Project documentation, never in this repository |
| Python 3 with `unicorn>=2.1` and `capstone>=5` | `python3 -m venv ...; pip install unicorn capstone` |
| Flutter (version from `.github/workflows/ci.yml`) | flutter.dev |

The emulator expects its own fixed paths (`/tmp/emu`, plus the firmware path
its `setup.sh` uses). `tool/emulator_bridge/run_bridge.py` only imports it
from the directory you name; nothing of the emulator is vendored here.

## Environment variables

| Variable | Meaning |
|---|---|
| `OPEN_DSP_EMULATOR_DIR` | Emulator directory. **Required**; without it the tests are skipped. |
| `OPEN_DSP_EMULATOR_PYTHON` | Python interpreter with the emulator's dependencies (default `python3`). |
| `OPEN_DSP_EMULATOR_FIRMWARE` | Firmware image, if not at the emulator's default path. |
| `OPEN_DSP_EMULATOR_SNAPSHOT` | Boot snapshot, if not `<dir>/boot.snap`. |

## Running

```sh
# once: install the emulator from the project documentation (its setup.sh)
python3 -m venv /tmp/emuvenv && /tmp/emuvenv/bin/pip install "unicorn>=2.1" "capstone>=5"

OPEN_DSP_EMULATOR_DIR=/tmp/emu \
OPEN_DSP_EMULATOR_PYTHON=/tmp/emuvenv/bin/python3 \
flutter test --tags emulator
```

The tests start the bridge themselves. Each emulated amp gets its own
loopback address (`127.0.0.2`, `127.0.0.3`, ...) on the regular device port
45455, like separate devices on a network. Linux answers on every
`127.x.y.z` address. On macOS add aliases first (the v119 tests use
`127.0.0.30`; `tool/emulator_runner/setup_macos.sh --aliases` does this
permanently):

```sh
for i in $(seq 2 5) $(seq 20 23) 30; do sudo ifconfig lo0 alias 127.0.0.$i up; done
```

The bridge can also run alone, for manual experiments:

```sh
/tmp/emuvenv/bin/python3 -I tool/emulator_bridge/run_bridge.py --amps 4 --loss 0.15
```

`--loss` drops datagrams inside the bridge in both directions.

## Tests

| Test | Amps | Loss | Checks |
|---|---|---|---|
| discovery | 1 | 0 | device name parses as a v118 identity without blocking issues |
| sync read | 1 | 0 | 2232-byte image, codec roundtrip byte for byte |
| group EQ | 4 | 0 | same concurrent scenario as the simulated sync harness; every band of every amp is the expected value or unchanged; ACKs accepted although never echoed |
| limiter | 1 | 0 | `V118Adapter.setLimiter` stored and confirmed by read-back |
| HP/LP Q = 0 | 1 | 0 | device state has Q = 0 on disabled HP/LP slots and passes preset validation (see below) |
| preset import | 1 | 0 | device's own state with two changes, imported via `V118Adapter.importPreset` and verified by sync read; peak thresholds reported unverified |
| group EQ under loss | 4 | 15 % | as above, with retransmissions actually happening |

A local run on a 4-core Linux container took about 70 s.

The app-level end-to-end run (the app's controllers against both emulators
in one show) is described in `doc/app-e2e-test.md`.

## Findings from the first runs (milestone 5)

1. **The device's ACK does not echo the datagram.** The emulated firmware
   answers every datagram with the same 10 bytes (`03d9 9401 01 0000 01 01
   ff`: mode 404, count 1, last length 0, step 1, state 1, pad 0xFF). Up to
   milestone 4 the engine only accepted ACKs that echoed the datagram's
   header, so against the emulator every write "failed" and only the
   read-back made single-packet writes succeed; a multi-packet import broke
   off after packet 1 and left the emulated device in an open import that
   swallowed all later reads. The engine now accepts any ACK of the device
   for the one datagram in flight and keeps relying on read-back. The
   simulated amp in `test/support/` now sends this ACK format too.
2. **Device state has Q = 0 on disabled HP/LP slots.** Our preset validator
   required Q > 0 for every slot, so the device's own state could not be
   imported back unchanged, which blocked the v118 output mode change and
   the restore after an erased preset slot. Decision: a stored Q = 0 is now
   accepted on disabled slots 0 and 9 only. Enabled slots, PEQ slots and
   single-band writes still require Q > 0. Extended in December 2026
   (finding E2E-1, `doc/app-e2e-test.md`): Q = 0 is accepted in slots 0
   and 9 whether enabled or not, and the app no longer sends a Q there.

## CI: self-hosted runner on macOS

`.github/workflows/emulator.yml` runs the v118 and the v119 emulator tests on
a self-hosted runner with the labels `self-hosted`, `macOS` and
`open-dsp-emulator`, normally a developer Mac. The emulators and firmware
stay in a local folder on that machine; self-hosted runners cost no Actions
minutes. The regular CI never runs these tests (there they are skipped).

Triggers:

- **By hand** (Actions > Emulator integration > Run workflow), on any branch;
  input `platform` = `both`, `v118` or `v119`.
- **After a push to `main`** that touches `lib/core/`, the integration
  tests, the bridges, the runner scripts, `pubspec.*` or the workflow.
  UI-only, docs-only or other test-only pushes start nothing. The repository
  variable `OPEN_DSP_EMULATOR_AUTORUN=false` switches this off. While the
  Mac is offline the job waits in the queue; a newer push replaces it.
  GitHub drops a job that waited 24 hours.
- **Never on pull requests**: a self-hosted runner should only run what it
  was asked to run, and an offline runner would leave PR checks hanging.

Setup in short (step by step: `tool/emulator_runner/setup_macos.sh` header):

1. Copy the emulators from the project documentation outside the repository:
   `tool/emulator_runner/setup_macos.sh --from <bundle.zip or folder> --aliases`.
   It creates `~/open-dsp-emulator/{v118,v119,firmware,venv}`, installs
   `unicorn` and `capstone` into the venv, adds the loopback aliases
   (also after a reboot, via a LaunchDaemon) and prints the settings.
2. Add a runner (Settings > Actions > Runners > New self-hosted runner,
   macOS), configure it with `--labels open-dsp-emulator`, and append the
   printed settings to the runner's `.env` file. Start it with `./run.sh` or
   as a service (`./svc.sh install && ./svc.sh start`).
3. Optional: set the repository variable `OPEN_DSP_EMULATOR_AUTORUN=false`
   to stop the automatic runs after pushes to `main`.

The job first runs `tool/emulator_runner/check_setup.sh`, which fails
loudly if a folder, the firmware, the Python packages or a loopback alias is
missing, instead of letting every test skip. It also points `/tmp/emu` at
`OPEN_DSP_EMULATOR_DIR`: the v118 emulator reads its memory image from that
fixed path and puts it first on its module path, and macOS clears `/tmp` on
reboot. Repository variables with the names of the environment variables
above override the runner's `.env`.

A run on a 4-core Linux container with the bundle layout took about 80 s
(v118) plus 15 s (v119).

## Several runners on one Mac

One runner does one job at a time. To let the Apple builds, the UI tests
and the emulator tests run side by side, the Mac runs three runners:

| Runner | Folder | Extra label | Runs |
|---|---|---|---|
| `marvin-mac-emulator` | `~/actions-runner` | `open-dsp-emulator` | emulator tests, or any Apple build |
| `marvin-mac-2` | `~/actions-runner-2` | `open-dsp-ui` | *Build macOS + UI tests*, or any Apple build |
| `marvin-mac-3` | `~/actions-runner-3` | none | *Build iOS* (any runner with `self-hosted, macOS`) |

`tool/emulator_runner/add_runners.sh` adds runners 2 and 3 (asks for one
registration token, copies `.env`/`.path` from `~/actions-runner`, installs
each as a LaunchAgent).

What would clash if two jobs ran at once, and how it is avoided:

- **Emulator tests:** the bridges bind fixed loopback addresses
  (`127.0.0.2`-`5`, `.20`-`23`, `.30`) on port 45455, the engine binds the
  controller port 45454, and the v118 emulator uses `/tmp/emu`. Only one
  runner has the `open-dsp-emulator` label, so emulator jobs queue.
- **UI integration tests:** they open the real app window and share the
  app's data folder and App Nap setting (same bundle id). Only one runner
  has `open-dsp-ui`.
- **Builds:** each runner has its own work folder (so its own `build/` and
  Xcode DerivedData entry, which is keyed by project path), its own Flutter
  SDK in its tool cache and its own `PUB_CACHE` (set in its `.env`).
  `~/actions-runner` keeps `~/.pub-cache`.

Three is the useful number on a 10-core M1 Max: one run has at most three
Mac jobs (iOS build, macOS + UI tests, emulator), and the two labelled jobs
cannot use more runners anyway. A fourth runner would only let two iOS
builds compete for the same cores. Each extra runner needs about 5 GB of
disk (Flutter SDK, pub cache, build output).

## Newer platform (v119) emulator (milestone 9)

`test/integration/emulator_v119_test.dart` runs the `V119Adapter` against
the newer platform's emulator through `tool/emulator_bridge/run_bridge_v119.py`.
Like the v118 emulator it is not part of this repository and must never be.

| Variable | Meaning |
|---|---|
| `OPEN_DSP_V119_EMULATOR_DIR` | Emulator directory (the one with `roundtrip/net.py`). **Required**; without it these tests are skipped. |
| `OPEN_DSP_EMULATOR_PYTHON` | Python interpreter with `unicorn` and `capstone` (shared with the v118 tests). |

```sh
# copy the emulator from the project documentation, e.g. to /tmp/emu119
OPEN_DSP_V119_EMULATOR_DIR=/tmp/emu119 \
OPEN_DSP_EMULATOR_PYTHON=/tmp/emuvenv/bin/python3 \
flutter test --tags emulator test/integration/emulator_v119_test.dart
```

How the bridge differs from the v118 one (details in its header):

- The emulator runs the firmware's network handler per received datagram.
  While the firmware polls for the next datagram of a multi-datagram
  message, the bridge sends out the ACK it produced and waits for the next
  datagram, so the controller sees one ACK per datagram as from a device.
- The emulated display loop runs for minutes after an import; the bridge
  limits it to a few million instructions per call. The imported state is
  already in place by then (checked by sync read).
- The amp is named `39404B06-106119-SIM` at boot (gain class 39, our own
  suffix). Its EEPROM starts erased (0xFF), so the tests import a valid
  state first.
- No loss injection: the firmware blocks for the rest of a multi-datagram
  message, so a dropped datagram would stall the emulation, not model a
  network.

| Test | Checks |
|---|---|
| identity, sync read | 2687-byte state, v118 part decodes |
| import | 2687-byte file verified with the ignored fields left out; thresholds stored; scene name "PC Recall" written by the firmware |
| limiter | write in range verified; release 50 ACKed but ignored by the firmware, and refused by the adapter |
| noise gate threshold | `ParameterController` write of code 87, verified |
| output mode | single command 49 + read-back; output high-pass slot 0 changed by the firmware and reported |
| v118 file | converted and imported; the firmware changes the input volumes itself (0 dB became -18 dB) |
| FIR, scenes, heartbeat | FIR read (2080 bytes, bypassed), 40-slot directory, clearing names, 92-byte heartbeat |

Not covered, because the emulator does not reproduce it: scene save and
recall (no EEPROM write), FIR tap read-back (zero taps are answered, so a
verified FIR load cannot pass there), change notices to a second controller.
A local run took about 15 s including the 7-second boot.
