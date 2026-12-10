/// Device-independent control engine: protocol framing, per-device sessions
/// with verified writes, and non-destructive group EQ.
library;

export 'group/filter_engine.dart';
export 'model/filter_band.dart';
export 'model/float32.dart';
export 'model/sd_v118.dart';
export 'model/validation.dart';
export 'protocol/checksum.dart';
export 'protocol/filter_commands.dart';
export 'protocol/frame.dart';
export 'protocol/function_codes.dart';
export 'session/device_router.dart';
export 'session/device_session.dart';
export 'transport/datagram_transport.dart';
export 'transport/udp_transport.dart';
