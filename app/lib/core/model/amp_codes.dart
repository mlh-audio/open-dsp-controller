/// Input source codes of the device state ([ParameterKind.source]), order
/// [derived] from the vendor software: 0 analog, 1 network audio, 2 AES.
///
/// From [automatic] on, the amp switches on signal loss (input priorities)
/// and the code also tells what is active now: code modulo 3. The app only
/// writes 0 to 3; the newer platform's firmware drops anything else.
abstract final class InputSource {
  static const int analog = 0;
  static const int network = 1;
  static const int aes = 2;
  static const int automatic = 3;

  static bool isAutomatic(int code) => code >= automatic;

  /// The source that is active with [code].
  static int active(int code) => code % 3;
}

/// How the two outputs of a pair work together ([ParameterKind.bridge]).
/// Derived from the vendor software, not proven on an amp yet. The single
/// command stores only 0 and 1; [parallel] can arrive with an import.
enum PairMode {
  bridged(0),
  stereo(1),
  parallel(2);

  const PairMode(this.code);
  final int code;

  static PairMode? fromCode(int code) => values.where((m) => m.code == code).firstOrNull;
}
