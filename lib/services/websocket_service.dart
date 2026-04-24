// lib/services/websocket_service.dart
// Connexion WebSocket au backend pour recevoir les scans RFID en temps réel
// Remplace l'écoute Firebase RTDB directe

import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as ws_status;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'api_service.dart';

class WebSocketService {
  // Même host que l'API mais protocole ws://
  static const String _wsBaseUrl = kIsWeb 
      ? 'ws://localhost:3000/ws' 
      : 'ws://192.168.252.5:3000/ws';

  WebSocketChannel? _channel;
  StreamController<Map<String, dynamic>>? _controller;
  Timer? _reconnectTimer;
  bool _intentionalClose = false;
  String? _token;

  Stream<Map<String, dynamic>> get events =>
      _controller?.stream ?? const Stream.empty();

  /// Connecte au WebSocket avec le JWT de l'étudiant
  Future<void> connect() async {
    _token = await ApiService.getToken();
    if (_token == null) return;

    _controller ??= StreamController<Map<String, dynamic>>.broadcast();
    _intentionalClose = false;
    _doConnect();
  }

  void _doConnect() {
    try {
      final uri = Uri.parse('$_wsBaseUrl?token=$_token');
      _channel = WebSocketChannel.connect(uri);

      _channel!.stream.listen(
        (raw) {
          try {
            final data = jsonDecode(raw as String) as Map<String, dynamic>;
            _controller?.add(data);
          } catch (_) {}
        },
        onDone: _onDisconnected,
        onError: (_) => _onDisconnected(),
        cancelOnError: false,
      );
    } catch (_) {
      _onDisconnected();
    }
  }

  void _onDisconnected() {
    if (_intentionalClose) return;
    // Reconnexion automatique après 5 secondes
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), _doConnect);
  }

  /// Déconnecte proprement
  void disconnect() {
    _intentionalClose = true;
    _reconnectTimer?.cancel();
    _channel?.sink.close(ws_status.normalClosure);
    _controller?.close();
    _controller = null;
    _channel = null;
  }
}

// Singleton global
final wsService = WebSocketService();
