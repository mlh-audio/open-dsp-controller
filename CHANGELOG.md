# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Entries are grouped by milestone until the first release (`v0.1.0`); version
tags start with that release.

## [Unreleased]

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
