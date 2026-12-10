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
`127.x.y.z` address. On macOS add aliases first:

```sh
for i in $(seq 2 5) $(seq 20 23); do sudo ifconfig lo0 alias 127.0.0.$i up; done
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
   single-band writes still require Q > 0.

## CI

`.github/workflows/emulator.yml` runs only by manual dispatch, on a
self-hosted runner with the label `open-dsp-emulator` where the emulator is
installed. Configure the runner's environment (or repository variables of the
same names) with the variables above. The regular CI never runs these tests;
there they are reported as skipped.
