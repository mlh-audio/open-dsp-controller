# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Entries are grouped by milestone until the first release (`v0.1.0`); version
tags start with that release.

## [Unreleased]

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
