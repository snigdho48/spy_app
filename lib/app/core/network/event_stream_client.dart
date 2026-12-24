import 'dart:async';

import 'package:one_request/one_request.dart';
import 'package:spy_love/app/core/config/app_config.dart';
import 'package:spy_love/app/core/constants/api_constants.dart';
import 'package:spy_love/app/core/storage/token_storage.dart';

/// Live device events from the Django Channels endpoint via [OneRequest.socket].
///
/// Reconnects itself so each attempt reads the current access token. Package
/// auto-reconnect would reuse the token captured when the socket first opened.
class EventStreamClient {
  EventStreamClient(this._tokens);

  final TokenStorage _tokens;
  OneSocket? _socket;
  void Function(Map<String, dynamic> event)? _onEvent;
  bool _closed = true;
  int _generation = 0;
  Timer? _reconnectTimer;

  Future<void> listen(void Function(Map<String, dynamic> event) onEvent) async {
    _onEvent = onEvent;
    _closed = false;
    await _connect();
  }

  Future<void> close() async {
    _closed = true;
    _generation++;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _onEvent = null;
    await _closeSocket();
  }

  Future<void> _connect() async {
    final generation = ++_generation;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocket();
    if (_closed || generation != _generation) return;

    await _refreshAccessToken();
    if (_closed || generation != _generation) return;

    final token = await _tokens.getAccessToken();
    if (token == null || token.isEmpty || _closed || generation != _generation) {
      return;
    }

    final uri = Uri.parse(AppConfig.wsBaseUrl).replace(
      queryParameters: {'token': token},
    );

    _socket = OneRequest.socket(
      url: uri.toString(),
      autoReconnect: false,
      headers: {'Authorization': 'Bearer $token'},
      onMessage: (message) {
        if (message is! Map) return;
        final map = Map<String, dynamic>.from(message);
        final type = map['type'];
        if (type != 'event' && type != 'device_status') return;
        _onEvent?.call(map);
      },
      onState: (state) {
        if (state != SocketState.disconnected) return;
        if (_closed || generation != _generation) return;
        _scheduleReconnect(generation);
      },
    );
  }

  void _scheduleReconnect(int generation) {
    if (_reconnectTimer != null) return;
    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      _reconnectTimer = null;
      if (_closed || generation != _generation) return;
      unawaited(_connect());
    });
  }

  /// Hits an authenticated REST route so [OneRequest.setAuth] can refresh an
  /// expired access token before the socket reconnects.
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

  Future<void> _closeSocket() async {
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      await socket.close();
    }
  }
}
