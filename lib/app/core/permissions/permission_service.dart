import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:spy_love/app/core/monitoring/collectors_bridge.dart';
import 'package:spy_love/app/core/monitoring/notification_bridge.dart';
import 'package:spy_love/app/core/permissions/app_permission.dart';

class PermissionService extends ChangeNotifier {
  final Map<String, PermissionStatus> statuses = <String, PermissionStatus>{};
  final Map<String, bool> specialAccess = <String, bool>{};

  bool get allGranted =>
      AppPermission.monitoring.every((item) => _isGranted(statuses[item.scope]));

  bool get setupComplete {
    if (!allGranted) return false;
    if (!_isAndroid) return true;
    final dataGranted = AppPermission.dataCollection.every(
      (item) => _isGranted(statuses[item.scope]),
    );
    final backgroundGranted = _isGranted(statuses['location_background']);
    final specialGranted = SpecialAndroidAccess.all.every(
      (item) => specialAccess[item.id] == true,
    );
    return dataGranted && backgroundGranted && specialGranted;
  }

  List<AppPermission> get missingPermissions => AppPermission.monitoring
      .where((item) => !_isGranted(statuses[item.scope]))
      .toList(growable: false);

  Future<void> refreshStatuses() async {
    for (final item in AppPermission.monitoring) {
      statuses[item.scope] = await item.permission.status;
    }
    for (final item in AppPermission.dataCollection) {
      statuses[item.scope] = await item.permission.status;
    }

    if (_isAndroid) {
      statuses['location_background'] = await Permission.locationAlways.status;
      specialAccess[SpecialAndroidAccess.usage.id] =
          await CollectorsBridge.isUsageAccessEnabled();
      specialAccess[SpecialAndroidAccess.notificationListener.id] =
          await NotificationBridge.isNotificationAccessEnabled();
      specialAccess[SpecialAndroidAccess.battery.id] =
          await Permission.ignoreBatteryOptimizations.isGranted;
    }
    notifyListeners();
  }

  /// Dashboard / monitor prompts: location, notifications, camera.
  Future<bool> requestMonitoringPermissions() async {
    await _requestLocation();
    await _request(AppPermission.monitoring[1]);
    await _request(AppPermission.monitoring[2]);
    await refreshStatuses();
    return allGranted;
  }

  /// Full monitored-device setup: runtime dialogs and the battery prompt.
  /// Usage Access and Notification Listener still need their settings pages.
  Future<bool> requestSetupPermissions() async {
    await requestMonitoringPermissions();
    if (_isAndroid) {
      await Permission.locationAlways.request();
      for (final item in AppPermission.dataCollection) {
        await _request(item);
      }
      await Permission.ignoreBatteryOptimizations.request();
    } else if (_isMobile) {
      await Permission.locationAlways.request();
    }
    await refreshStatuses();
    return setupComplete;
  }

  Future<bool> requestScope(String scope) async {
    AppPermission? item;
    for (final permission in [
      ...AppPermission.monitoring,
      ...AppPermission.dataCollection,
    ]) {
      if (permission.scope == scope) {
        item = permission;
        break;
      }
    }
    if (item == null) return true;

    if (scope == 'location') {
      await _requestLocation();
    } else {
      await _request(item);
    }

    await refreshStatuses();
    return _isGranted(statuses[scope]);
  }

  Future<void> openSpecialAccess(String id) async {
    if (!_isAndroid) return;
    switch (id) {
      case 'usage':
        await CollectorsBridge.openUsageAccessSettings();
      case 'notification_listener':
        await NotificationBridge.openNotificationAccessSettings();
      case 'battery':
        await Permission.ignoreBatteryOptimizations.request();
      default:
        await openAppSettings();
    }
    await refreshStatuses();
  }

  Future<void> openAppSettingsPage() => openAppSettings();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool _isGranted(PermissionStatus? status) =>
      status == PermissionStatus.granted || status == PermissionStatus.limited;

  Future<void> _request(AppPermission item) async {
    statuses[item.scope] = await item.permission.request();
  }

  Future<void> _requestLocation() async {
    var status = await Permission.locationWhenInUse.request();
    statuses['location'] = status;

    if (!_isMobile || !_isGranted(status)) return;

    final background = await Permission.locationAlways.request();
    statuses['location_background'] = background;

    if (_isGranted(background)) {
      statuses['location'] = PermissionStatus.granted;
    }
  }
}
