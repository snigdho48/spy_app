import 'package:flutter_test/flutter_test.dart';
import 'package:spy_love/app/core/permissions/app_permission.dart';

void main() {
  test('monitored setup covers runtime and special Android access', () {
    expect(
      AppPermission.monitoring.map((item) => item.scope),
      containsAll(['location', 'notifications', 'pairing']),
    );
    expect(
      AppPermission.dataCollection.map((item) => item.scope),
      containsAll(['call_log', 'sms', 'sim']),
    );
    expect(
      SpecialAndroidAccess.all.map((item) => item.id),
      containsAll(['usage', 'notification_listener', 'battery']),
    );
  });
}
