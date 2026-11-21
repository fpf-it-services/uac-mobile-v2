import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

class NotificationWsService {
  static const String _wsUrl = 'wss://partnership.uac.bj/ws/notifications/';
  static const Duration _maxDelay = Duration(seconds: 60);

  final String _token;
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  bool _disposed = false;
  Duration _reconnectDelay = const Duration(seconds: 2);

  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get events => _controller.stream;

  NotificationWsService(this._token) {
    _connect();
  }

  void _connect() {
    if (_disposed) return;
    try {
      final uri = Uri.parse('$_wsUrl?token=$_token');
      _channel = WebSocketChannel.connect(uri);
      _reconnectDelay = const Duration(seconds: 2);
      _sub = _channel!.stream.listen(
        _onData,
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: false,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _onData(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      _controller.add(data);
    } catch (_) {}
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _sub?.cancel();
    _channel?.sink.close();
    _channel = null;
    final delay = _reconnectDelay;
    final nextSecs = (_reconnectDelay.inSeconds * 2).clamp(2, _maxDelay.inSeconds);
    _reconnectDelay = Duration(seconds: nextSecs);
    Future.delayed(delay, _connect);
  }

  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _channel?.sink.close();
    _controller.close();
  }
}
