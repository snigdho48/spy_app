import 'dart:async';
import 'dart:convert';

import 'package:one_request/one_request.dart';
import 'package:spy_love/app/core/config/app_config.dart';
import 'package:spy_love/app/core/constants/api_constants.dart';
import 'package:spy_love/app/core/storage/token_storage.dart';

/// Per-session WebSocket transport for live screen frames via
/// [OneRequest.socket], talking to the Django Channels `ScreenShareConsumer`.
///
/// Frames are relayed only — nothing is persisted. The monitored device is the
/// publisher ([sendFrame]); the monitor is a read-only viewer ([onFrame]).
/// Connection is still gated server-side on an active `screen` consent scope
/// and sharing-pause state; the consumer closes the socket if either changes.
class ScreenStreamClient {
  ScreenStreamClient(this._tokens);

  final TokenStorage _tokens;
  OneSocket? _socket;
  String? _sessionWsPath;
  void Function(Map<String, dynamic> frame)? _onFrame;
  void Function(Map<String, dynamic> signal)? _onSignal;
  void Function()? _onClosed;
  bool _closed = true;
  int _generation = 0;
  Timer? _reconnectTimer;

  bool get isConnected => _socket?.state == SocketState.connected;

  /// Connects to the session socket.
  ///
  /// [onFrame] receives decoded `screen.frame` payloads (base64 JPEG + size).
  /// [onSignal] receives the full `screen.signal` control message. The control
  /// payload is nested under `data` (e.g. `data.signal == 'ended' | 'paused'`)
  /// because the backend consumer relays only `{type, session_id, data}` and
  /// drops any top-level fields.
  Future<bool> connect(
    String sessionWsPath, {
    void Function(Map<String, dynamic> frame)? onFrame,
    void Function(Map<String, dynamic> signal)? onSignal,
    void Function()? onClosed,
  }) async {
    await close();
    _sessionWsPath = sessionWsPath;
    _onFrame = onFrame;
    _onSignal = onSignal;
    _onClosed = onClosed;
    _closed = false;
    return _connect();
  }

  Future<bool> _connect() async {
    final generation = ++_generation;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocket();
    if (_closed || generation != _generation) return false;

    await _refreshAccessToken();
    if (_closed || generation != _generation) return false;

    final token = await _tokens.getAccessToken();
    final path = _sessionWsPath;
    if (token == null || token.isEmpty || path == null || path.isEmpty) {
      return false;
    }

    final uri = Uri.parse(AppConfig.screenWsUrl(path)).replace(
      queryParameters: {'token': token},
    );

    _socket = OneRequest.socket(
      url: uri.toString(),
      autoReconnect: false,
      headers: {'Authorization': 'Bearer $token'},
      onMessage: (message) {
        if (message is! Map) return;
        final map = Map<String, dynamic>.from(message);
        switch (map['type']) {
          case 'screen.frame':
            _onFrame?.call(map);
            break;
          case 'screen.signal':
            _onSignal?.call(map);
            break;
          case 'screen.closed':
            _onClosed?.call();
            break;
        }
      },
      onState: (state) {
        if (state != SocketState.disconnected) return;
        if (_closed || generation != _generation) return;
        _scheduleReconnect(generation);
      },
    );
    return true;
  }

  void _scheduleReconnect(int generation) {
    if (_reconnectTimer != null) return;
    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      _reconnectTimer = null;
      if (_closed || generation != _generation) return;
      unawaited(_connect());
    });
  }

  Future<void> _refreshAccessToken() async {
    final client = OneRequest(
      baseUrl: AppConfig.apiBaseUrl,
      headers: AppConfig.defaultHeaders,
    );
    await client.send<Map<String, dynamic>>(
      url: ApiConstants.authMe,
      method: RequestType.GET,
      loader: false,
      resultOverlay: false,
    );
  }

  /// Publisher-only: push one JPEG frame (base64) with its dimensions.
  void sendFrame({required String jpegBase64, required int width, required int height}) {
    _socket?.send({
      'type': 'screen.frame',
      'data': {
        'image': jpegBase64,
        'w': width,
        'h': height,
        'ts': DateTime.now().millisecondsSinceEpoch,
      },
    });
  }

  /// Sends a `screen.signal` control message (e.g. ended/paused).
  ///
  /// The signal and any extras are nested under `data` so they survive the
  /// backend consumer relay, which preserves only `{type, session_id, data}`.
  void sendSignal(String signal, [Map<String, dynamic>? extra]) {
    final data = <String, dynamic>{'signal': signal};
    if (extra != null) data.addAll(extra);
    _socket?.send({
      'type': 'screen.signal',
      'data': data,
    });
  }

  Future<void> close() async {
    _closed = true;
    _generation++;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _sessionWsPath = null;
    _onFrame = null;
    _onSignal = null;
    _onClosed = null;
    await _closeSocket();
  }

  Future<void> _closeSocket() async {
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      await socket.close();
    }
  }

  /// Decodes the base64 JPEG payload from an [onFrame] message, or null.
  static List<int>? decodeFrameBytes(Map<String, dynamic> frame) {
    final data = frame['data'];
    if (data is! Map) return null;
    final image = data['image'];
    if (image is! String || image.isEmpty) return null;
    try {
      return base64Decode(image);
    } catch (_) {
      return null;
    }
  }
}
