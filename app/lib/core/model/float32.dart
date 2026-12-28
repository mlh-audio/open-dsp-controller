import 'dart:typed_data';

final Float32List _f32 = Float32List(1);

/// Rounds [v] to the nearest IEEE-754 single, as stored on the device.
double toFloat32(double v) {
  _f32[0] = v;
  return _f32[0];
}

Uint8List float32Bytes(double v) {
  final b = ByteData(4)..setFloat32(0, v, Endian.little);
  return b.buffer.asUint8List();
}
