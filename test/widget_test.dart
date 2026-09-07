// Smoke tests. The default `flutter create` test referenced `MyApp` (this
// project's root widget is `TameriApp`) so it never compiled - replaced here
// with small tests that actually run. Real widget/integration coverage is
// still TODO.

import 'package:flutter_test/flutter_test.dart';
import 'package:tameri_network/core/utils/app_logger.dart';

void main() {
  test('AppLog never throws', () {
    expect(() => AppLog.d('debug line'), returnsNormally);
    expect(() => AppLog.w('warn line'), returnsNormally);
    expect(() => AppLog.e('error line', Exception('boom')), returnsNormally);
  });
}
