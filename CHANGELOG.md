# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Entries are grouped by milestone until the first release (`v0.1.0`); version
tags start with that release.

## [Unreleased]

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
