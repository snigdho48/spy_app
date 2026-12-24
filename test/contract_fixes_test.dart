import 'package:flutter_test/flutter_test.dart';
import 'package:spy_love/app/modules/device_detail/models/device_event_model.dart';
import 'package:spy_love/app/modules/device_detail/repositories/screen_share_repository.dart';
import 'package:spy_love/app/modules/device_detail/views/event_detail_view.dart';

DeviceEventModel _event(String type, Map<String, dynamic> payload) {
  return DeviceEventModel(
    id: 'evt-1',
    deviceId: 'dev-1',
    eventType: type,
    payload: payload,
    eventTimestamp: DateTime.utc(2026, 12, 23),
  );
}

void main() {
  test('pending screen poll reads the backend results wrapper', () {
    final session = ScreenShareRepository.pendingSessionFromPayload({
      'results': [
        {
          'id': 'sess-1',
          'device_id': 'dev-1',
          'status': 'requested',
          'ws_url': 'ws/v1/screen/sess-1/',
        },
      ],
    });

    expect(session, isNotNull);
    expect(session!.id, 'sess-1');
    expect(session.status, 'requested');
  });

  test('pending screen poll returns null when results are empty', () {
    expect(
      ScreenShareRepository.pendingSessionFromPayload({'results': []}),
      isNull,
    );
  });

  test('event presentation reads collector payload keys', () {
    final sms = EventPresentation.from(
      _event('sms.received', {'from': '+1555', 'body': 'On my way'}),
    );
    expect(sms.title, '+1555');
    expect(sms.preview, 'On my way');

    final call = EventPresentation.from(
      _event('call.log', {
        'number': '+1555',
        'type': 'incoming',
        'duration_seconds': 12,
      }),
    );
    expect(call.preview, 'incoming');

    final chat = EventPresentation.from(
      _event('message.notification', {
        'app': 'com.whatsapp',
        'title': 'Dad',
        'text': 'Hi',
      }),
    );
    expect(chat.title, 'Dad');
    expect(chat.preview, 'Hi');
  });
}
