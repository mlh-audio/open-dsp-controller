# Open DSP Controller

Cross-platform controller (Flutter: macOS, Windows, iPadOS) for networked DSP
power amplifiers that speak the UDP protocol documented in this project.

**Status: milestone 1, control engine only.** No UI yet, and nothing in this
repository has been run against real hardware.

## What is in milestone 1

`lib/core/` is pure Dart (no Flutter dependency) and contains:

| Part | File | What it does |
|---|---|---|
| Framing | `protocol/frame.dart`, `protocol/checksum.dart` | 10-byte transport header, 10-byte command header, 3-byte checksum, 450-byte split. Byte-compatible with the documented v118 sender, including its packet-count quirk. Reassembly tolerates reordering. |
| Per-device session | `session/device_session.dart` | One session per device: own target address, own FIFO job queue, one datagram in flight, ACK per datagram with resend **to the same device only**, client-side monotonic sequence numbers. |
| Read-back verification | `DeviceSession.transact` | Read state, write only what differs, read back, compare. Repeats on mismatch or timeout. A write counts as done only when the read-back matches. |
| Routing | `session/device_router.dart` | One shared socket; incoming datagrams go to the session of their source host. |
| Filter commands | `protocol/filter_commands.dart` | Encoders for single-band filter writes (codes 30-34). Refuse non-finite floats and invalid slots as a last line of defence. |
| Validation | `model/validation.dart` | Rejects NaN/Inf and out-of-range values before anything is sent: filter freq/gain/Q/type, plus channel index, volume, matrix gain, delay, limiter and load. Hard rules (finite, Q > 0, 0 < freq <= 24 kHz) always apply; the ranges themselves are app-side placeholders until confirmed on real devices. |
| Non-destructive group EQ | `group/filter_engine.dart` | Writes only the changed fields (freq / gain / Q / type) of PEQ slots 1-8 per member. Never writes high-pass (slot 0) or low-pass (slot 9); the read-back must show them unchanged. Honest result per member. |

### Why the session works this way

The device's ACK carries no sequence number, so an ACK cannot be tied to the
command that caused it. The engine mitigates this, it cannot remove it:

1. Each device has its own session, so ACKs and retries never cross devices.
2. Only one datagram per device is in flight, and any ACK from that device
   confirms it. Against the v118 emulator the device's ACK is a fixed header
   that does not echo the acknowledged datagram at all (milestone 5 finding),
   so nothing better is possible.
3. A late or duplicated ACK can therefore confirm the wrong datagram. That is
   why **every write is confirmed by read-back**, and the read-back is the
   only thing that marks a write as done.

## Tests

```sh
flutter test
```

`test/sync_harness_test.dart` runs 8 **simulated** amps on a virtual network
with 15 % packet loss in both directions, random latency (reordering), and 2 %
duplication. Group EQ changes and per-channel high-pass changes run
concurrently. Over 25 seeds it checks 100 % convergence, an honest per-member
result, and that no group operation ever wrote high-pass or low-pass. A second
run uses latency up to 400 ms so ACKs arrive after the timeout and get
misattributed; the read-back catches and repairs those. A negative control
shows that a fire-and-forget client sending the full EQ block loses writes and
wipes high-pass filters, so the harness does detect failures.

`test/core/protocol_vectors_test.dart` checks the framing, ACKs, reassembly
and filter command encoders byte for byte against vectors in
`test/vectors/protocol_v118.json`. The vectors come from the project's Python
reference framing script via `tool/protocol_vectors/generate.py` (the script
itself is in the project documentation, not in this repository). They prove
parity with that reference, not hardware behaviour. The receiver differs from
the reference in two documented places: it accepts empty-body frames, and it
completes a 450-byte frame that announces two datagrams but sends one.

**What the harness proves, and what it does not:** it proves that this engine
converges against simulated amps written from our protocol documentation. It
does not prove anything about real hardware or the vendor firmware (its
timing, its handling of interleaved packets, or its own quirks). Firmware
quirks are handled by workarounds in later milestones, not fixed.

## Repository rules

- Clean-room: protocol and file formats are rebuilt from our own documentation.
  No decompiled vendor code, no vendor names or logos in the product.
- Never commit firmware images, emulator snapshots, memory dumps, Python
  pickles or credentials. `.gitignore` blocks the usual file types.

## Changelog

See `CHANGELOG.md`. Every milestone PR adds its entry there.

## License

Proprietary. Copyright (c) 2026 Marvin Luca Hannas. All rights reserved.
No use, copying or distribution without written permission, see `LICENSE`.
Third-party dependencies keep their own licenses, see `NOTICE`.

## Integration tests against the emulator (optional)

`test/integration/` runs the engine over real UDP sockets against an
**emulated** v118 amplifier: the firmware executed on a CPU emulator with
software models of network chip, EEPROM and DSP. The emulator, the firmware
image and its snapshots are not in this repository and must never be
committed. Without `OPEN_DSP_EMULATOR_DIR` these tests are skipped. See
[doc/emulator_integration.md](doc/emulator_integration.md).

