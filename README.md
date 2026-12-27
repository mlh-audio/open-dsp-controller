# Open DSP Controller

**Control networked 4-channel DSP power amplifiers from one app, on macOS,
Windows and iPad.** See every amp and channel at a glance, tune EQ, crossover,
FIR and limiters, and run the show with groups and scenes.

![EQ page of a top speaker: the curve with six active bands, below it the table with type, frequency, gain and Q](doc/screenshots/eq.png)

> [!NOTE]
> **Pre-release.** Nothing here has run against real amplifier hardware yet.
> The app is tested against simulated amps and firmware emulators only. All
> pictures show the built-in demo show. "Open DSP Controller" is a working
> title.

## Signal processing

- **Computed response:** magnitude, phase and group delay of the whole filter
  chain, from the same biquad model for every curve in the app. It assumes a
  sample rate of 48 kHz
  ([filter_response.dart](app/lib/core/model/filter_response.dart)).
- **EQ as FIR:** turns EQ bands into 512 taps, either linear phase (5.33 ms
  latency) or with the phase of the EQ (no added latency). The app shows the
  largest deviation before anything is sent
  ([eq_to_fir.dart](app/lib/core/fir/eq_to_fir.dart)).
- **Crossover phase correction:** a FIR takes back the phase shift of high-pass
  and low-pass and leaves their level alone, so the crossover keeps its slopes
  and becomes linear phase
  ([crossover_phase.dart](app/lib/core/fir/crossover_phase.dart)).
- **The trade-off:** 512 taps at 48 kHz are 10.7 ms. For a Linkwitz-Riley
  crossover with 24 dB/oct, 5.33 ms of latency correct the phase from about
  150 Hz, 9.33 ms from about 80 Hz. A correction counts as working up to 10° of
  remaining phase and 1 dB of level change.
- **Tests:** the designs are checked in
  [eq_to_fir_test.dart](app/test/core/eq_to_fir_test.dart) and
  [crossover_phase_test.dart](app/test/core/crossover_phase_test.dart). All curves
  are computed, not measured.

![Overview: four amps with the level, load, temperature and status of every channel, details of the selected channel on the right](doc/screenshots/overview.png)

## Highlights

- **Whole system in one place.** Finds amps on the local network and shows
  signal, load, temperature and gain reduction live.
- **Groups across amps.** One fader, one mute and a shared EQ for all subs,
  tops or monitors. A group never touches a channel's high-pass or low-pass.
- **Nothing is assumed.** After every change the app reads the value back
  from the amp. What cannot be verified is marked as such.
- **Made for the show.** A 2 s hold guards changes that could damage a
  speaker or make a whole amp suddenly loud or silent. Mute all takes a 1 s
  hold, and the operating lock can limit the app to levels, mutes and scenes.
- **Work offline.** Prepare a show without amps, then compare show and amps
  and decide for each amp which state counts.
- **Undo, English and German, dark and light.**

## A tour of the app

[Start](#start) · [Overview](#overview) · [Live page](#live-page) ·
[Groups](#groups) · [Scenes](#scenes) · [EQ](#eq) · [Crossover](#crossover) ·
[FIR](#fir) · [Limiter](#limiter) · [Matrix and sources](#matrix-and-sources) ·
[Amp page](#amp-page) · [More pages](#more-pages)

### Start

Create a show, open a recent one or drop a show file onto the window. A show
holds all amps, groups and scenes. Earlier versions of a show are kept, and
the demo show lets you try everything without an amp.

![Start screen with the recently opened shows and the demo show](doc/screenshots/start.png)

### Overview

The picture above. Every amp with its channels in one table: signal, gain
reduction, voltage, load, temperature, status, level and mute. Select a channel
to see its details, its computed frequency response and its signal flow on the
right. Select several channels to make a group.

### Live page

The page for the show itself, here on an iPad. Every group gets one strip with
a fader, a mute and a level meter per channel. A strip says when a limiter is
working or when only some of its channels are muted. The current scene and what
changed since is at the top.

![Live page on an iPad: one fader strip each for subs, tops, delays and monitors](doc/screenshots/live.png)

### Groups

Channels of any amps, controlled together. The group level is relative, so the
balance between the channels stays. The group EQ uses a few reserved bands of
every channel; a band that is already in use is never overwritten without
asking. Single channels can be left out of the group EQ.

![Group page of the subs with group level, channels and group EQ](doc/screenshots/groups.png)

### Scenes

A scene saves levels, filters, limiters and groups of all amps, in the show and
in a memory slot of every amp. The table shows how each scene differs from the
current state before you recall it. Scenes do not change FIR filters.

![Scenes page with three scenes and their differences to the current state](doc/screenshots/scenes.png)

### EQ

Eight parametric bands per channel, on inputs and outputs. Drag the points in
the curve or type the values into the table. The first picture on this page
shows it.

- **Filter types:** peaking, low and high shelf, allpass, and Butterworth,
  Bessel or freely adjustable low-pass and high-pass.
- **Views:** frequency response, phase or group delay. The phase can also be
  drawn over the curve. For a small window there is a large curve.
- **Compare:** lay the curve of another output over it, for example sub and
  top, and see their sum. A/B switches between two sets of bands.
- **Reuse:** copy an EQ to another channel, save it as a file, or turn it into
  a FIR filter.
- **The row above** shows the whole signal path of the channel. Each block
  opens its own page.

The curves are computed from the filter values, not measured.

### Crossover

High-pass and low-pass of a channel, with Butterworth, Bessel or Linkwitz-Riley
characteristic and slopes from 12 to 48 dB per octave. Here the phase is drawn
over the curve, with its axis on the right. For outputs the app can also
compute FIR filters that take back the phase shift of the crossover.

![Crossover page of a sub with high-pass, low-pass and the phase over the curve](doc/screenshots/crossover.png)

### FIR

Load a FIR filter with up to 512 taps from a text or CSV file. The page shows
its curve next to the response of the whole channel. The output can be muted
while the filter is sent. On the newer amp platform, loading a FIR is not
proven yet, because its emulator does not return the taps.

![FIR page with a loaded linear-phase filter and its curve](doc/screenshots/fir.png)

### Limiter

RMS and peak limiter with live gain reduction. Enter the power handling and
impedance of the speaker, and the app calculates both thresholds. Raising a
limiter above the speaker's limit needs a 2 s hold.

![Limiter page with RMS limiter, peak limiter and the calculation from speaker data](doc/screenshots/limiter.png)

### Matrix and sources

The matrix sends any input to any output, with its own level per crossing. Each
input has a source page for its connection and for level and delay matching.
Newer amps can also switch to a second source when the signal is lost.

![Matrix page with four inputs and four outputs](doc/screenshots/matrix.png)

### Amp page

Everything about the amp as a whole: name and location, network setup, power
class and bridge, standby, memory slots and preset files. The newer platform
also has a blink signal to find the amp in the rack.

![Amp page with names, device information, network and memory slots](doc/screenshots/amp.png)

### More pages

- **Gate:** mutes an output when the signal falls below the threshold.
- **Output:** Low-Z, 70 V or 100 V mode, nominal impedance and measured load.
- **Speaker presets:** save crossover, limiters and, if wanted, EQ and FIR of a
  speaker, apply them to any output and lock them there.
- **Problems and log:** what is wrong, where, and what to do about it.
- **Settings:** language, theme, network connection, operating lock and more.

## Try it without an amp

There are no ready-made downloads yet. With the Flutter version pinned in
[`.github/workflows/ci.yml`](.github/workflows/ci.yml) (`FLUTTER_VERSION`) and
Xcode (macOS, iPad) or Visual Studio with the C++ desktop workload (Windows):

```sh
cd app
flutter pub get
flutter run -d macos      # or: -d windows, or an iPad device id
```

Then choose **Open demo show** on the start screen. Four simulated amps run
inside the app, and nothing is sent to the network. Please note the
[license](#license): the code is public to read, not free to use.

## Under the hood

Built with Flutter. The engine in `app/lib/core/` is pure Dart without any UI. Each
amp has its own queue with one message at a time, and a write counts as done
only when the read-back matches. Two amp platforms are supported (firmware v118
and v119); unknown devices are never written to. Known firmware quirks are
handled by workarounds in the app.

| Document | Content |
|---|---|
| [doc/development.md](doc/development.md) | Architecture, tests, CI and repository rules |
| [doc/show-file-format.md](doc/show-file-format.md) | Show file format v1 |
| [doc/ui-testing.md](doc/ui-testing.md) | How the UI is tested and rules for new UI code |
| [doc/app-e2e-test.md](doc/app-e2e-test.md) | End-to-end test: coverage and findings |
| [doc/emulator_integration.md](doc/emulator_integration.md) | Tests against the firmware emulators |
| [doc/ui-spec.md](doc/ui-spec.md), [doc/ui-design-addendum.md](doc/ui-design-addendum.md) | UI specification and design notes (the app has moved on since) |
| [.claude/CLAUDE.md](.claude/CLAUDE.md) | Rules and commands for work with Claude Code |
| [doc/CHANGELOG.md](doc/CHANGELOG.md) | All changes; version tags start with `v0.1.0` |

## How this is built

Concept, requirements, audio design decisions and review by Marvin Luca Hannas;
implementation with AI-assisted development (Claude Code).

## License

Proprietary. Copyright (c) 2026 Marvin Luca Hannas. All rights reserved.
No use, copying or distribution without written permission, see
[LICENSE](LICENSE). Third-party dependencies keep their own open-source
licenses, see [NOTICE](NOTICE); the app lists them on its About screen.
