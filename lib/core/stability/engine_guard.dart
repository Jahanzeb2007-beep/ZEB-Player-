import 'package:flutter/foundation.dart';

/// Local-only isolation for calls into optional playback engines.
class EngineGuard {
  EngineGuard._();

  static Future<void> run(
    String engine,
    String operation,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on Object catch (error, stack) {
      debugPrint('ZEB engine [$engine] $operation failed: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  static Future<T?> capture<T>(
    String engine,
    String operation,
    Future<T> Function() action,
  ) async {
    try {
      return await action();
    } on Object catch (error, stack) {
      debugPrint('ZEB engine [$engine] $operation failed: $error');
      debugPrintStack(stackTrace: stack);
      return null;
    }
  }

  static void runSync(String engine, String operation, void Function() action) {
    try {
      action();
    } on Object catch (error, stack) {
      debugPrint('ZEB engine [$engine] $operation failed: $error');
      debugPrintStack(stackTrace: stack);
    }
  }
}

/// Tracks each engine attempt once for one playback attempt.
class EngineAttemptTracker {
  final Set<String> _attempted = <String>{};
  bool begin(String engine) => _attempted.add(engine);
  bool contains(String engine) => _attempted.contains(engine);
  void forget(String engine) => _attempted.remove(engine);
  void clear() => _attempted.clear();
}
