import 'dart:typed_data';

import '../core/core.dart';
import 'fleet.dart';
import 'show_library.dart';

/// The open show (addendum decision 3: every session is a show). Holds the
/// show file and the app-side data of its library entry. Amp labels and
/// locations live here; the show is their source of truth, the fleet shows
/// them.
///
/// The device states in the show are snapshots of the last read: in live
/// mode the device stays the authority; the show is sent to the amps only
/// on request (show sync, U7).
class ShowSession {
  ShowSession({
    required this.id,
    required this.show,
    this.demo = false,
    List<String>? hosts,
    Set<String>? dismissedHints,
    this.preparedOffline = false,
    Iterable<String>? pendingSend,
    Map<String, Uint8List>? offlineBase,
  }) : hosts = [...?hosts],
       dismissedHints = {...?dismissedHints} {
    if (pendingSend != null) this.pendingSend.addAll(pendingSend);
    if (offlineBase != null) this.offlineBase.addAll(offlineBase);
    for (final a in show.amps) {
      final h = a.host;
      if (h != null && !this.hosts.contains(h)) this.hosts.add(h);
    }
  }

  /// Library id; demo shows are never saved.
  final String id;
  final ShowFile show;
  final bool demo;

  /// Every IP the show opens, in the order they were added.
  final List<String> hosts;
  final Set<String> dismissedHints;

  /// Something changed since the last save.
  bool dirty = false;

  /// Amps whose show state was prepared offline (or came from a show
  /// file) and may differ from the device (U7, spec 8.3). While an amp is
  /// listed, [capture] keeps the show's state: nothing is overwritten and
  /// nothing is sent until the user sends the show or takes the device's
  /// state. An amp leaves the list by itself when the device already holds
  /// the show's state.
  final Set<String> pendingSend = {};

  /// The show is edited offline (or was opened from a file) and has not
  /// been connected since: connecting compares every amp first.
  bool preparedOffline;
  DateTime? savedAt;

  /// Per amp id: the state when offline work began (design v4 11, "n
  /// Änderungen vorbereitet"). Kept until the show is connected again.
  final Map<String, Uint8List> offlineBase = {};

  /// Offline work begins: every amp without a base keeps its current state
  /// as the base the prepared changes are counted against.
  void beginOffline() {
    for (final a in show.amps) {
      offlineBase.putIfAbsent(a.id, () => Uint8List.fromList(a.stateView));
    }
  }

  /// Values of the amp at [host] changed since offline work began: its
  /// stand-in's state against the base (only parameters [where] accepts);
  /// 0 without a base or state.
  int preparedChanges(String host, Fleet fleet, {bool Function(DeviceParameter p)? where}) {
    final a = ampOf(host);
    final base = a == null ? null : offlineBase[a.id];
    final now = fleet.device(host)?.parameters?.store.image;
    if (a == null || base == null || now == null || base.length != now.length) return 0;
    var n = 0;
    for (final p in ShowEditor.parametersOf(a)) {
      if ((where == null || where(p)) && p.differs(now, base)) n++;
    }
    return n;
  }

  String get name => show.name;

  ShowAmp? ampOf(String host) => show.amps.where((a) => a.host == host).firstOrNull;

  /// Takes the read state of every amp of [fleet] into the show: a new
  /// [ShowAmp] for an amp read the first time (labelled with its fleet
  /// label or device name), the latest state and MAC otherwise. Labels of
  /// the show go to the fleet. Returns true if the show changed.
  bool capture(Fleet fleet) {
    var changed = false;
    for (final d in fleet.devices) {
      final image = d.parameters?.store.image;
      final identity = d.identity;
      final platform = identity == null ? null : ShowPlatform.of(identity.generation);
      final mac = d.info?.macText?.toUpperCase();
      final validMac = mac != null && ShowAmp.isValidMac(mac) ? mac : null;
      var amp = ampOf(d.host);
      if (amp == null && validMac != null) {
        // Same MAC at a new IP: same amp (spec 3.1).
        amp = show.amps.where((a) => a.mac == validMac).firstOrNull;
        if (amp != null) {
          amp.host = d.host;
          changed = true;
        }
      }
      if (image == null || platform == null || image.length != platform.stateLength) {
        if (amp != null && amp.label != d.label) d.label = amp.label;
        continue;
      }
      if (amp == null) {
        amp = ShowAmp(
          id: show.newId('amp'),
          label: d.label ?? d.info?.name ?? d.host,
          platform: platform,
          state: image,
          host: d.host,
          mac: validMac,
        );
        show.amps.add(amp);
        changed = true;
      } else if (!preparedOffline && pendingSend.contains(amp.id)) {
        // Prepared offline: the show keeps its state; the same state on the
        // device ends the comparison.
        if (amp.platform == platform && _same(amp.stateView, image) && _firsMatch(amp, d)) {
          pendingSend.remove(amp.id);
          changed = true;
        }
        if (d.label != amp.label) d.label = amp.label;
        continue;
      } else if (amp.platform == platform && !_same(amp.stateView, image)) {
        amp.state = image;
        changed = true;
      }
      if (validMac != null && amp.mac != validMac) {
        amp.mac = validMac;
        changed = true;
      }
      if (d.label != amp.label) d.label = amp.label;
    }
    if (changed) dirty = true;
    return changed;
  }

  /// The show's FIR filters match the ones read from [d] (outputs not
  /// read yet count as matching; the dialog compares them once read).
  static bool _firsMatch(ShowAmp amp, FleetDevice d) {
    final firs = amp.firs;
    if (firs == null) return true;
    for (var ch = 0; ch < firs.length; ch++) {
      final f = d.firs[ch]?.filter;
      if (f != null && !firs[ch].compareTo(f).matches) return false;
    }
    return true;
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Renames the show. Empty names are refused.
  bool rename(String name) {
    final n = name.trim();
    if (n.isEmpty || n == show.name) return false;
    show.name = n;
    dirty = true;
    return true;
  }

  /// Renames the amp at [host] (app-side label; the device name with its
  /// class and platform stays as it is). False before its state is read.
  bool setAmpLabel(Fleet fleet, String host, String label) {
    final l = label.trim();
    capture(fleet);
    final amp = ampOf(host);
    if (amp == null || l.isEmpty) return false;
    if (amp.label != l) {
      amp.label = l;
      dirty = true;
    }
    fleet.device(host)?.label = l;
    return true;
  }

  /// Location of the amp at [host] (for example "Stage left"); may be empty.
  bool setLocation(Fleet fleet, String host, String location) {
    capture(fleet);
    final amp = ampOf(host);
    if (amp == null) return false;
    final l = location.trim();
    if (amp.location != l) {
      amp.location = l;
      dirty = true;
    }
    return true;
  }

  String locationOf(String host) => ampOf(host)?.location ?? '';

  /// Rated output voltage (data sheet) of the amp at [host] for the class
  /// check; null clears it.
  bool setRatedVrms(Fleet fleet, String host, double? volts) {
    capture(fleet);
    final amp = ampOf(host);
    if (amp == null) return false;
    if (amp.ratedVrms != volts) {
      amp.ratedVrms = volts;
      dirty = true;
    }
    return true;
  }

  double? ratedVrmsOf(String host) => ampOf(host)?.ratedVrms;

  void addHost(String host) {
    if (hosts.contains(host)) return;
    hosts.add(host);
    dirty = true;
  }

  /// Removes the amp at [host] from the show, also from groups and scenes.
  /// Returns what was taken out, so [restoreRemoved] can put it back (one
  /// undo step, DECISIONS 16).
  RemovedAmp removeHost(String host) {
    final hostIndex = hosts.indexOf(host);
    hosts.remove(host);
    final amp = ampOf(host);
    final r = RemovedAmp(
      host: host,
      hostIndex: hostIndex,
      amp: amp,
      ampIndex: amp == null ? -1 : show.amps.indexOf(amp),
      groups: [for (final g in show.groups) g.copy()],
      pendingSend: amp != null && pendingSend.contains(amp.id),
      muteAllBefore: amp == null ? null : show.muteAll?.before[amp.id],
      offlineBase: amp == null ? null : offlineBase[amp.id],
      scenes: {
        if (amp != null)
          for (final sc in show.scenes)
            sc.id: (amp: sc.amps[amp.id], stored: sc.storedIn.contains(amp.id)),
      },
    );
    if (amp != null) {
      show.amps.remove(amp);
      for (final g in show.groups) {
        g.members.removeWhere((m) => m.ampId == amp.id);
        g.peqExcluded.removeWhere((m) => m.ampId == amp.id);
        g.peqConflicts.removeWhere((c) => c.member.ampId == amp.id);
      }
      pendingSend.remove(amp.id);
      show.muteAll?.before.remove(amp.id);
      offlineBase.remove(amp.id);
      for (final s in show.scenes) {
        s.amps.remove(amp.id);
        s.storedIn.remove(amp.id);
      }
    }
    dirty = true;
    return r;
  }

  /// Puts back what [removeHost] took out: the IP at its place, the amp
  /// with its channels, its group memberships and its scene snapshots.
  void restoreRemoved(RemovedAmp r) {
    if (!hosts.contains(r.host)) {
      hosts.insert(r.hostIndex < 0 ? hosts.length : r.hostIndex.clamp(0, hosts.length), r.host);
    }
    final amp = r.amp;
    if (amp != null && !show.amps.contains(amp)) {
      show.amps.insert(r.ampIndex.clamp(0, show.amps.length), amp);
      // Only this amp's channels: groups made or edited since stay.
      final editor = ShowEditor(show);
      for (final g in r.groups) {
        editor.restoreGroupMembers(g, (m) => m.ampId == amp.id);
      }
      if (r.pendingSend) pendingSend.add(amp.id);
      final mute = r.muteAllBefore;
      if (mute != null) show.muteAll?.before[amp.id] = mute;
      final base = r.offlineBase;
      if (base != null) offlineBase[amp.id] = base;
      for (final sc in show.scenes) {
        final e = r.scenes[sc.id];
        if (e == null) continue;
        final snap = e.amp;
        if (snap != null) sc.amps[amp.id] = snap;
        if (e.stored) sc.storedIn.add(amp.id);
      }
    }
    dirty = true;
  }

  /// The same amp moved to another IP (discovery, same MAC): the show
  /// entry follows.
  void moveHost(String from, String to) {
    final i = hosts.indexOf(from);
    if (i >= 0) {
      hosts[i] = to;
    } else if (!hosts.contains(to)) {
      hosts.add(to);
    }
    final amp = ampOf(from);
    if (amp != null) amp.host = to;
    dirty = true;
  }

  void dismissHint(String hint) {
    if (dismissedHints.add(hint)) dirty = true;
  }

  ShowEntry entry(DateTime now) => ShowEntry(
    id: id,
    name: show.name,
    modified: now,
    ampCount: show.amps.length,
    groupCount: show.groups.length,
    sceneCount: show.scenes.length,
    hosts: List.of(hosts),
    dismissedHints: Set.of(dismissedHints),
    offline: preparedOffline,
    pendingSend: pendingSend.toList()..sort(),
    offlineBase: preparedOffline ? Map.of(offlineBase) : const {},
  );
}

/// What [ShowSession.removeHost] took out of the show (undo of "Aus der
/// Show entfernen").
class RemovedAmp {
  RemovedAmp({
    required this.host,
    required this.hostIndex,
    required this.amp,
    required this.ampIndex,
    required this.groups,
    required this.pendingSend,
    required this.muteAllBefore,
    required this.offlineBase,
    required this.scenes,
  });

  final String host;
  final int hostIndex;
  final ShowAmp? amp;
  final int ampIndex;

  /// All groups as they were before (memberships of this amp included).
  final List<ShowGroup> groups;
  final bool pendingSend;
  final List<bool>? muteAllBefore;
  final Uint8List? offlineBase;

  /// Per scene id: the amp's snapshot in it and whether the scene was
  /// stored in the amp's slot.
  final Map<String, ({ShowAmp? amp, bool stored})> scenes;
}
