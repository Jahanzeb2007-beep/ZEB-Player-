import 'package:flutter/foundation.dart';

/// Used inside a `catch` block where the failure is harmless and the app simply carries on
/// (closing a socket that is already closed, a cancelled timer, a platform call on an old phone ...).
///
/// The error is no longer swallowed without a trace: in a debug build it is printed with the place
/// it came from, so a real problem can still be found. In a release build it costs nothing and prints
/// nothing (no file names, no personal data, nothing leaves the phone).
void ignoredError(String where, Object caught) {
  if (kDebugMode) debugPrint('ZEB ignored [$where]: $caught');
}
