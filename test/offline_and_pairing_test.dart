import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:spy_love/app/core/monitoring/event_upload_queue.dart';
import 'package:spy_love/app/modules/pairing/models/consent_scope.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('spy_love_queue_');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
  });

  test('offline event queue stores and clears batches', () async {
    await EventUploadQueue.enqueue(
      deviceId: 'dev-1',
      events: [
        {
          'event_type': 'location.update',
          'payload': {'lat': 1, 'lng': 2},
          'idempotency_key': 'loc-1',
        },
      ],
    );

    expect(await EventUploadQueue.eventCount(), 1);
    final pending = await EventUploadQueue.load();
    expect(pending, hasLength(1));
    expect(pending.first['device_id'], 'dev-1');

    await EventUploadQueue.clear();
    expect(await EventUploadQueue.eventCount(), 0);
  });

  test('pairing catalog still includes live screen', () {
    expect(ConsentScope.all.map((scope) => scope.id), contains('screen'));
  });

  test('pairing catalog includes contacts camera and microphone', () {
    final ids = ConsentScope.all.map((scope) => scope.id).toSet();
    expect(ids, containsAll(['contacts', 'camera', 'microphone']));
  });
}
