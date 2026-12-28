import 'package:flutter/foundation.dart';

/// For controllers that wait for amps or files: an answer that arrives
/// after [dispose] (the app is quitting) no longer notifies anyone.
mixin QuietAfterDispose on ChangeNotifier {
  bool _gone = false;

  @override
  void notifyListeners() {
    if (!_gone) super.notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}
