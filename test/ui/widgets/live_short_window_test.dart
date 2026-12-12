// Live page in a short window (Mac UI test runner): the group columns
// scroll instead of overflowing.

import 'dart:ui';


import '../flows/flows.dart';
import '../support/app_harness.dart';

void main() {
  testApp('live page works in a short window', livePageFlow, size: const Size(1100, 520));
}
