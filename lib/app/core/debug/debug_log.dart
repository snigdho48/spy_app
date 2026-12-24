import 'package:flutter/foundation.dart';
import 'package:spy_love/app/core/debug/debug_log_stub.dart'
    if (dart.library.io) 'package:spy_love/app/core/debug/debug_log_io.dart';

/// Debug session logger — writes NDJSON to a workspace log file on IO platforms.
abstract final class DebugLog {
  static const _sessionId = '5dd7fc';
  static const _logPath = r'D:\Spy_LOve\debug-5dd7fc.log';

  static void write({
    required String location,
    required String message,
    required String hypothesisId,
    Map<String, Object?> data = const {},
    String runId = 'pre-fix',
  }) {
    if (kIsWeb) return;

    final entry = <String, Object?>{
      'sessionId': _sessionId,
      'runId': runId,
      'hypothesisId': hypothesisId,
      'location': location,
      'message': message,
      'data': data,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    try {
      writeDebugLogLine(_logPath, entry);
    } catch (_) {}
  }
}
