import 'package:hive_flutter/hive_flutter.dart';

/// Durable FIFO queue for monitored-device event batches that could not upload.
class EventUploadQueue {
  EventUploadQueue._();

  static const _boxName = 'event_upload_queue';
  static const _pendingKey = 'pending';
  static const maxEvents = 2000;

  static Future<Box<dynamic>> _box() => Hive.openBox(_boxName);

  static Future<List<Map<String, dynamic>>> load() async {
    final box = await _box();
    final raw = box.get(_pendingKey);
    if (raw is! List) return <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<void> enqueue({
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async {
    if (deviceId.isEmpty || events.isEmpty) return;
    final pending = await load();
    pending.add({
      'device_id': deviceId,
      'events': events
          .map((event) => Map<String, dynamic>.from(event))
          .toList(),
    });
    await _save(_trim(pending));
  }

  static Future<void> replaceAll(List<Map<String, dynamic>> pending) async {
    await _save(_trim(pending));
  }

  static Future<void> clear() async {
    final box = await _box();
    await box.delete(_pendingKey);
  }

  static Future<int> eventCount() async {
    final pending = await load();
    var count = 0;
    for (final batch in pending) {
      final events = batch['events'];
      if (events is List) count += events.length;
    }
    return count;
  }

  static List<Map<String, dynamic>> _trim(List<Map<String, dynamic>> pending) {
    var total = 0;
    for (final batch in pending) {
      final events = batch['events'];
      if (events is List) total += events.length;
    }
    while (pending.isNotEmpty && total > maxEvents) {
      final first = pending.removeAt(0);
      final events = first['events'];
      if (events is List) total -= events.length;
    }
    return pending;
  }

  static Future<void> _save(List<Map<String, dynamic>> pending) async {
    final box = await _box();
    await box.put(_pendingKey, pending);
  }
}
