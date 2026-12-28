import 'dart:convert';
import 'dart:typed_data';

/// One preset (scene) slot as listed by the device.
class SceneSlot {
  const SceneSlot({required this.index, required this.name});

  /// Slot number on the wire, from 0.
  final int index;

  /// Name as stored, or null for an empty slot.
  final String? name;

  /// A slot without a name. The UI never offers to recall it: either it was
  /// never saved (recall loads 0xFF data) or its name was cleared.
  bool get isEmpty => name == null;

  @override
  String toString() => 'SceneSlot($index, ${name ?? 'empty'})';
}

/// The slot directory: reply to function 59, status 2, operation 0.
///
/// 32 bytes per slot, the name zero padded. "Null" marks an empty slot.
/// Evidence: v118 emulator (own probes Dec 2026): 768 bytes = 24 slots;
/// saved names appear at their slot, clearing writes "Null". The newer
/// platform's 1280-byte reply (40 slots) is [derived] from its size only.
class SceneDirectory {
  SceneDirectory(this.slots);

  /// Parses a directory reply. Throws [FormatException] if the length is not
  /// a whole number of 32-byte names.
  factory SceneDirectory.parse(Uint8List body) {
    if (body.isEmpty || body.length % nameLength != 0) {
      throw FormatException('scene directory must be n x $nameLength bytes, got ${body.length}');
    }
    return SceneDirectory([
      for (var i = 0; i < body.length ~/ nameLength; i++)
        SceneSlot(
          index: i,
          name: _name(Uint8List.sublistView(body, i * nameLength, (i + 1) * nameLength)),
        ),
    ]);
  }

  static const int nameLength = 32;

  /// Directory size of the v118 platform (24 slots, proven in emulation).
  static const int v118Length = 768;

  /// Directory size of the newer platform (40 slots, derived).
  static const int v119Length = 1280;

  /// The firmware's marker for an empty slot.
  static const String emptyName = 'Null';

  final List<SceneSlot> slots;

  int get slotCount => slots.length;

  SceneSlot operator [](int index) => slots[index];

  Iterable<SceneSlot> get used => slots.where((s) => !s.isEmpty);

  /// Encodes a directory (used by simulators and tests).
  static Uint8List encode(List<String?> names) {
    final out = Uint8List(names.length * nameLength);
    for (var i = 0; i < names.length; i++) {
      final n = latin1.encode(names[i] ?? emptyName);
      out.setRange(i * nameLength, i * nameLength + n.length, n);
    }
    return out;
  }

  static String? _name(Uint8List raw) {
    if (raw.every((b) => b == 0) || raw.every((b) => b == 0xFF)) return null;
    final end = raw.indexOf(0);
    final text = latin1.decode(end < 0 ? raw : raw.sublist(0, end));
    if (text == emptyName || text.isEmpty) return null;
    return text;
  }

  @override
  String toString() => 'SceneDirectory(${used.length}/$slotCount used)';
}
