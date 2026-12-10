import 'dart:typed_data';

/// Trailer appended to every command frame (3 bytes).
///
/// `n = len(frame) + 3`, then `[n >> 8, n & 0xFF, (sum(frame) + n + (n >> 8)) & 0xFF]`.
Uint8List frameChecksum(List<int> frame) {
  final n = frame.length + 3;
  var sum = 0;
  for (final b in frame) {
    sum += b;
  }
  return Uint8List.fromList([(n >> 8) & 0xFF, n & 0xFF, (sum + n + (n >> 8)) & 0xFF]);
}

/// Checks the trailer of a complete frame (header + body + 3 byte trailer).
///
/// Like the reference implementation this compares the low length byte and
/// the sum byte only; the high length byte is not checked.
bool verifyFrameChecksum(List<int> frame) {
  if (frame.length < 3) return false;
  final expected = frameChecksum(frame.sublist(0, frame.length - 3));
  return expected[1] == frame[frame.length - 2] && expected[2] == frame[frame.length - 1];
}
