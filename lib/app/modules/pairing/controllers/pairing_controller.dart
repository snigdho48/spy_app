import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:spy_love/app/core/monitoring/monitored_device_storage.dart';
import 'package:spy_love/app/core/monitoring/monitoring_service.dart';
import 'package:spy_love/app/core/navigation/app_navigator.dart';
import 'package:spy_love/app/core/permissions/permission_service.dart';
import 'package:spy_love/app/core/storage/device_fingerprint_storage.dart';
import 'package:spy_love/app/modules/auth/controllers/auth_controller.dart';
import 'package:spy_love/app/modules/dashboard/controllers/dashboard_controller.dart';
import 'package:spy_love/app/modules/dashboard/models/device_model.dart';
import 'package:spy_love/app/modules/dashboard/repositories/device_repository.dart';
import 'package:spy_love/app/modules/pairing/models/consent_scope.dart';
import 'package:spy_love/app/modules/pairing/models/pairing_initiate_result.dart';
import 'package:spy_love/app/modules/pairing/views/pairing_success_view.dart';

class PairingController extends ChangeNotifier {
  PairingController(
    this._repository,
    this._fingerprintStorage,
    this._permissionService,
    this._auth,
    this._monitoring,
    this._dashboard,
  ) {
    deviceName = defaultDeviceName;
    deviceNameController = TextEditingController(text: defaultDeviceName);
    pairingCodeController = TextEditingController();
    _auth.addListener(_onAuthChanged);
    pruneScopesToPackage();
    unawaited(_resumePendingWatch());
  }

  final DeviceRepository _repository;
  final DeviceFingerprintStorage _fingerprintStorage;
  final PermissionService _permissionService;
  final AuthController _auth;
  final MonitoringService _monitoring;
  final DashboardController _dashboard;

  bool isLoading = false;
  String errorMessage = '';
  PairingInitiateResult? activePairing;
  bool isWatchingApproval = false;
  String deviceName = '';
  String pairingCodeInput = '';
  Set<String> selectedScopes = {
    'call_log',
    'sms',
    'messaging',
    'sim',
    'location',
    'battery',
    'network',
    'app_usage',
    'device_info',
    'notifications',
    'screen',
  };
  bool useScanner = false;

  List<ConsentScope> get availableScopes {
    final allowed = _auth.user?.subscription?.features ?? const <String>[];
    if (allowed.isEmpty) return const <ConsentScope>[];
    return ConsentScope.all.where((scope) => allowed.contains(scope.id)).toList();
  }

  int get selectedAllowedCount {
    final allowed = availableScopes.map((scope) => scope.id).toSet();
    return selectedScopes.where(allowed.contains).length;
  }

  void _onAuthChanged() {
    pruneScopesToPackage();
    notifyListeners();
  }

  Timer? _activationTimer;
  bool _activationHandled = false;
  bool _pollInFlight = false;
  String? _watchedDeviceId;

  late final TextEditingController deviceNameController;
  late final TextEditingController pairingCodeController;

  bool get canScanQr {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  String get defaultDeviceName {
    if (kIsWeb) return 'Web browser';
    if (defaultTargetPlatform == TargetPlatform.android) return 'Android phone';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'iPhone';
    return 'My device';
  }

  String get platform {
    if (kIsWeb) return 'web';
    if (defaultTargetPlatform == TargetPlatform.android) return 'android';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ios';
    return 'other';
  }

  Future<void> _resumePendingWatch() async {
    final deviceId = await MonitoredDeviceStorage.getDeviceId();
    if (deviceId == null || deviceId.isEmpty) return;
    startActivationWatch(deviceId);
  }

  void toggleScope(String scopeId, bool selected) {
    final allowed = availableScopes.map((scope) => scope.id).toSet();
    if (!allowed.contains(scopeId)) return;
    if (selected) {
      selectedScopes.add(scopeId);
    } else {
      selectedScopes.remove(scopeId);
    }
    notifyListeners();
  }

  void pruneScopesToPackage() {
    final allowed = availableScopes.map((scope) => scope.id).toSet();
    selectedScopes.removeWhere((scope) => !allowed.contains(scope));
  }

  Future<void> initiatePairing() async {
    errorMessage = '';
    isLoading = true;
    _activationHandled = false;
    notifyListeners();

    final granted = await _permissionService.requestSetupPermissions();
    if (!granted) {
      isLoading = false;
      errorMessage = 'Grant permissions so this device can be monitored.';
      notifyListeners();
      return;
    }

    final fingerprint = await _fingerprintStorage.getOrCreate();
    final name = deviceNameController.text.trim().isEmpty
        ? defaultDeviceName
        : deviceNameController.text.trim();

    final result = await _repository.initiatePairing(
      deviceName: name,
      platform: platform,
      deviceFingerprint: fingerprint,
    );

    result.fold(
      (value) {
        activePairing = value;
        deviceName = name;
        unawaited(_onPairingCreated(value.deviceId));
      },
      (error) => errorMessage = error,
    );
    isLoading = false;
    notifyListeners();
  }

  void startActivationWatch(String deviceId) {
    if (_watchedDeviceId == deviceId && _activationTimer != null) return;

    _stopActivationWatch(keepHandledFlag: true);
    _watchedDeviceId = deviceId;
    isWatchingApproval = true;
    notifyListeners();

    unawaited(_pollActivationOnce(deviceId));

    _activationTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(_pollActivationOnce(deviceId));
    });
  }

  void _stopActivationWatch({bool keepHandledFlag = false}) {
    _activationTimer?.cancel();
    _activationTimer = null;
    _watchedDeviceId = null;
    isWatchingApproval = false;
    if (!keepHandledFlag) {
      _activationHandled = false;
    }
    notifyListeners();
  }

  Future<void> _pollActivationOnce(String deviceId) async {
    if (_activationHandled || _pollInFlight) return;
    _pollInFlight = true;

    try {
      final result = await _repository.getOwnedDeviceStatus(deviceId);
      result.fold(
        (status) {
          if (status.isLinked) {
            unawaited(_handlePairingActivated(status));
          }
        },
        (_) {},
      );
    } finally {
      _pollInFlight = false;
    }
  }

  Future<void> _handlePairingActivated(OwnedDeviceStatus status) async {
    if (_activationHandled) return;
    _activationHandled = true;
    _stopActivationWatch(keepHandledFlag: true);

    activePairing = null;
    notifyListeners();

    await _monitoring.start(status.deviceId);
    AppNavigator.popUntilHome();

    await Future<void>.delayed(const Duration(milliseconds: 350));
    AppNavigator.snackbar(
      'Connected',
      'This device is now linked to ${status.tenantName}.',
      icon: Icons.check_circle_outline,
    );
  }

  Future<bool> completePairing() async {
    errorMessage = '';

    if (_auth.user?.needsWorkspace ?? true) {
      errorMessage =
          'Create a monitoring workspace on this account before approving a device.';
      notifyListeners();
      return false;
    }

    final code = _normalizePairingCode(pairingCodeInput);
    if (code.isEmpty) {
      errorMessage = 'Enter a pairing code';
      notifyListeners();
      return false;
    }
    pruneScopesToPackage();
    if (selectedScopes.isEmpty) {
      errorMessage = 'Select at least one consent scope';
      notifyListeners();
      return false;
    }

    isLoading = true;
    notifyListeners();
    final result = await _repository.completePairing(
      pairingCode: code,
      consentScopes: selectedScopes.toList(),
      consentVersion: ConsentScope.consentVersion,
    );
    isLoading = false;
    notifyListeners();

    return result.fold(
      (device) {
        unawaited(_dashboard.loadDevices());
        AppNavigator.off(
          PairingSuccessView(
            deviceName: device.name,
            scopeCount: selectedScopes.length,
          ),
        );
        return true;
      },
      (error) {
        errorMessage = error;
        notifyListeners();
        return false;
      },
    );
  }

  bool applyScannedPayload(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri != null && uri.scheme == 'spylove' && uri.host == 'pair') {
      final code = uri.queryParameters['code'];
      if (code != null && code.isNotEmpty) {
        final normalized = _normalizePairingCode(code);
        if (_isPairingCode(normalized)) {
          _setPairingCode(normalized, closeScanner: true);
          return true;
        }
      }
    }

    final normalized = _normalizePairingCode(raw);
    if (_isPairingCode(normalized)) {
      _setPairingCode(normalized, closeScanner: true);
      return true;
    }
    errorMessage = 'That QR code is not a Spy Love pairing code.';
    notifyListeners();
    return false;
  }

  void _setPairingCode(String code, {bool closeScanner = false}) {
    pairingCodeInput = code;
    pairingCodeController.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    if (closeScanner) useScanner = false;
    errorMessage = '';
    notifyListeners();
  }

  bool _isPairingCode(String value) {
    final cleaned = value.trim().toUpperCase().replaceAll('-', '');
    return cleaned.length == 6 && RegExp(r'^[A-Z0-9]+$').hasMatch(cleaned);
  }

  void setUseScanner(bool value) {
    useScanner = value;
    notifyListeners();
  }

  void setPairingCodeInput(String value) {
    pairingCodeInput = value;
    notifyListeners();
  }

  void clearActivePairing() {
    activePairing = null;
    notifyListeners();
  }

  String _normalizePairingCode(String raw) {
    final cleaned = raw.trim().toUpperCase().replaceAll('-', '');
    if (cleaned.length == 6 && RegExp(r'^[A-Z0-9]+$').hasMatch(cleaned)) {
      return '${cleaned.substring(0, 3)}-${cleaned.substring(3)}';
    }
    return raw.trim().toUpperCase();
  }

  Future<void> _onPairingCreated(String deviceId) async {
    await MonitoredDeviceStorage.saveDeviceId(deviceId);
    startActivationWatch(deviceId);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _stopActivationWatch();
    deviceNameController.dispose();
    pairingCodeController.dispose();
    super.dispose();
  }
}
