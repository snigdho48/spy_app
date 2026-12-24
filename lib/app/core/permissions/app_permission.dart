import 'package:permission_handler/permission_handler.dart';

/// Maps backend consent scopes to OS runtime permissions.
class AppPermission {
  const AppPermission({
    required this.scope,
    required this.permission,
    required this.title,
    required this.description,
  });

  final String scope;
  final Permission permission;
  final String title;
  final String description;

  /// Core prompts used on every signed-in device (monitor or monitored).
  static const List<AppPermission> monitoring = [
    AppPermission(
      scope: 'location',
      permission: Permission.locationWhenInUse,
      title: 'Location',
      description: 'Required to share location updates when you grant consent.',
    ),
    AppPermission(
      scope: 'notifications',
      permission: Permission.notification,
      title: 'Notifications',
      description: 'Alerts you about monitoring status and consent changes.',
    ),
    AppPermission(
      scope: 'pairing',
      permission: Permission.camera,
      title: 'Camera',
      description: 'Scan QR codes to pair this device with your account.',
    ),
  ];

  /// Runtime prompts needed on the monitored phone after consent.
  ///
  /// [Permission.phone] covers READ_PHONE_STATE, READ_PHONE_NUMBERS, and
  /// READ_CALL_LOG when those entries are declared in AndroidManifest.xml.
  /// [Permission.sms] covers READ_SMS and RECEIVE_SMS.
  static const List<AppPermission> dataCollection = [
    AppPermission(
      scope: 'call_log',
      permission: Permission.phone,
      title: 'Phone & call log',
      description: 'Read call history (numbers, duration, type).',
    ),
    AppPermission(
      scope: 'sms',
      permission: Permission.sms,
      title: 'SMS',
      description: 'Read text message history on this device.',
    ),
    AppPermission(
      scope: 'sim',
      permission: Permission.phone,
      title: 'SIM & phone number',
      description: 'Read active SIM numbers and detect SIM insert/remove events.',
    ),
  ];
}

/// Special Android access that cannot be granted from a runtime dialog.
class SpecialAndroidAccess {
  const SpecialAndroidAccess({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;
  final String title;
  final String description;

  static const usage = SpecialAndroidAccess(
    id: 'usage',
    title: 'Usage Access',
    description: 'Turn on Usage Access so app-usage consent can be collected.',
  );

  static const notificationListener = SpecialAndroidAccess(
    id: 'notification_listener',
    title: 'Notification Listener',
    description:
        'Enable notification access so chat-app alerts can be shared with consent.',
  );

  static const battery = SpecialAndroidAccess(
    id: 'battery',
    title: 'Ignore battery optimizations',
    description:
        'Lets monitoring keep running when Android would otherwise sleep the app.',
  );

  static const List<SpecialAndroidAccess> all = [
    usage,
    notificationListener,
    battery,
  ];
}
