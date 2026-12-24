import 'dart:convert';
import 'dart:io';

/// Writes one NDJSON line. Native and desktop only.
void writeDebugLogLine(String path, Map<String, Object?> entry) {
  File(path).writeAsStringSync(
    '${jsonEncode(entry)}\n',
    mode: FileMode.append,
    flush: true,
  );
}
