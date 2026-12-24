import 'package:spy_love/app/core/constants/api_constants.dart';
import 'package:spy_love/app/core/network/api_service.dart';
import 'package:spy_love/app/core/network/http_method.dart';
import 'package:spy_love/app/core/types/either.dart';
import 'package:spy_love/app/modules/device_detail/models/screen_share_session.dart';

/// REST client for consent-scoped live screen-share sessions.
///
/// Mirrors the backend contract in `apps.devices.presentation`. Every call
/// is gated server-side by the `screen` consent scope + sharing-pause state;
/// this client only moves the session through its lifecycle and never carries
/// frame data (frames use [ScreenStreamClient]).
class ScreenShareRepository {
  ScreenShareRepository(this._api);

  final ApiService _api;

  /// Monitor requests a live view of [deviceId]. 201 -> session (requested).
  Future<Either<ScreenShareSession, String>> requestSession(
    String deviceId,
  ) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.deviceScreenRequest(deviceId),
      method: HttpMethod.post,
    );
    if (result.isLeft) {
      return Left(ScreenShareSession.fromJson(result.left));
    }
    return Right(result.right);
  }

  /// Monitored owner polls for a pending/active session on their own device.
  /// Returns `Left(null)` when there is nothing to act on.
  Future<Either<ScreenShareSession?, String>> pendingForOwner(
    String deviceId, {
    bool loader = false,
  }) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.deviceScreenPending(deviceId),
      method: HttpMethod.get,
      loader: loader,
      resultOverlay: false,
    );
    if (result.isLeft) {
      final session = pendingSessionFromPayload(result.left);
      return Left(session);
    }
    return Right(result.right);
  }

  /// Monitored owner accepts and starts sharing (after the OS grant).
  Future<Either<ScreenShareSession, String>> startSession(
    String sessionId, {
    bool loader = false,
  }) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.screenShareStart(sessionId),
      method: HttpMethod.post,
      loader: loader,
    );
    if (result.isLeft) {
      return Left(ScreenShareSession.fromJson(result.left));
    }
    return Right(result.right);
  }

  /// Monitored owner declines the request.
  Future<Either<ScreenShareSession, String>> denySession(
    String sessionId,
  ) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.screenShareDeny(sessionId),
      method: HttpMethod.post,
    );
    if (result.isLeft) {
      return Left(ScreenShareSession.fromJson(result.left));
    }
    return Right(result.right);
  }

  /// Either side ends the session. Idempotent server-side.
  Future<Either<ScreenShareSession, String>> endSession(
    String sessionId, {
    String? reason,
  }) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.screenShareEnd(sessionId),
      method: HttpMethod.post,
      body: reason != null ? {'reason': reason} : null,
      resultOverlay: false,
    );
    if (result.isLeft) {
      return Left(ScreenShareSession.fromJson(result.left));
    }
    return Right(result.right);
  }

  /// Backend pending poll returns `{results: [session, ...]}`. Older payloads
  /// with a top-level `id` are still accepted.
  static ScreenShareSession? pendingSessionFromPayload(Map<String, dynamic> data) {
    if (data['id'] != null) {
      return ScreenShareSession.fromJson(data);
    }
    final results = data['results'];
    if (results is! List || results.isEmpty) return null;
    for (final item in results) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final status = map['status']?.toString();
      if (status == 'requested' || status == 'active') {
        return ScreenShareSession.fromJson(map);
      }
    }
    final first = results.first;
    if (first is Map) {
      return ScreenShareSession.fromJson(Map<String, dynamic>.from(first));
    }
    return null;
  }

  Future<Either<ScreenShareSession, String>> status(String sessionId) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.screenShareStatus(sessionId),
      method: HttpMethod.get,
      loader: false,
      resultOverlay: false,
    );
    if (result.isLeft) {
      return Left(ScreenShareSession.fromJson(result.left));
    }
    return Right(result.right);
  }
}
