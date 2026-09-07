import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../network/api_constants.dart';
import '../storage/secure_storage.dart';
import '../utils/app_logger.dart';

class WebSocketService {
  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  WebSocketChannel? _channel;
  StreamSubscription? _sub;

  bool _isConnected = false;
  bool _connecting = false;
  bool _manuallyDisconnected = false;
  int _attempt = 0;
  Timer? _reconnectTimer;

  static const _baseBackoff = Duration(seconds: 2);
  static const _maxBackoff = Duration(seconds: 60);

  // Stream controllers to broadcast different events
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final _typingController = StreamController<Map<String, dynamic>>.broadcast();
  final _notificationController = StreamController<Map<String, dynamic>>.broadcast();
  final _presenceController = StreamController<Map<String, dynamic>>.broadcast();
  final _postController = StreamController<Map<String, dynamic>>.broadcast();
  final _walletController = StreamController<Map<String, dynamic>>.broadcast();
  final _verificationController = StreamController<Map<String, dynamic>>.broadcast();

  // Expose streams
  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;
  Stream<Map<String, dynamic>> get typingStream => _typingController.stream;
  Stream<Map<String, dynamic>> get notificationStream => _notificationController.stream;
  Stream<Map<String, dynamic>> get presenceStream => _presenceController.stream;
  Stream<Map<String, dynamic>> get postStream => _postController.stream;
  Stream<Map<String, dynamic>> get walletStream => _walletController.stream;
  Stream<Map<String, dynamic>> get verificationStream => _verificationController.stream;

  bool get isConnected => _isConnected;

  Future<void> connect() async {
    if (_isConnected || _connecting) return;
    _connecting = true;
    _manuallyDisconnected = false;

    try {
      final token = await SecureStorage.getToken();
      if (token == null) {
        AppLog.w('WebSocket: no token, not connecting');
        return;
      }

      // NOTE: token is passed as a query param because the backend currently
      // reads it from Query(...). Move to a post-connect auth frame once the
      // backend supports it (tokens in URLs leak to logs).
      final wsUrl = '${ApiConstants.wsUrl}/ws?token=$token';
      final channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      await channel.ready; // throws if the handshake fails

      _channel = channel;
      _isConnected = true;
      _attempt = 0;
      AppLog.d('WebSocket connected');

      _sub = channel.stream.listen(
        (data) {
          try {
            final decoded = jsonDecode(data as String);
            if (decoded is Map<String, dynamic>) _handleIncomingMessage(decoded);
          } catch (e) {
            AppLog.e('WebSocket parse error', e);
          }
        },
        onDone: () {
          AppLog.w('WebSocket closed (code ${_channel?.closeCode})');
          _isConnected = false;
          _scheduleReconnect();
        },
        onError: (Object error) {
          AppLog.e('WebSocket stream error', error);
          _isConnected = false;
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
    } catch (e) {
      AppLog.e('WebSocket connection failed', e);
      _isConnected = false;
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  void _scheduleReconnect() {
    if (_manuallyDisconnected) return;
    _reconnectTimer?.cancel();

    final delayMs =
        (_baseBackoff.inMilliseconds * (1 << _attempt)).clamp(0, _maxBackoff.inMilliseconds);
    _attempt = (_attempt + 1).clamp(0, 10);

    AppLog.d('WebSocket reconnecting in ${delayMs}ms');
    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () async {
      if (_manuallyDisconnected || _isConnected) return;
      // Don't reconnect if the user has since signed out.
      if (await SecureStorage.getToken() == null) {
        AppLog.w('WebSocket: signed out, abandoning reconnect');
        return;
      }
      await connect();
    });
  }

  void _handleIncomingMessage(Map<String, dynamic> message) {
    final type = message['type'];
    switch (type) {
      case 'new_message':
      case 'message_read':
      case 'message_edited':
      case 'message_deleted':
        _messageController.add(message);
        break;
      case 'typing':
        _typingController.add(message);
        break;
      case 'new_notification':
        _notificationController.add(message);
        break;
      case 'post_liked':
      case 'post_commented':
        _postController.add(message);
        break;
      case 'wallet_updated':
        _walletController.add(message);
        break;
      case 'verification_status':
        _verificationController.add(message);
        break;
      case 'online':
      case 'offline':
        _presenceController.add(message);
        break;
      default:
        AppLog.d('WebSocket: unhandled message type: $type');
    }
  }

  void sendTypingIndicator(String conversationId, bool isTyping) {
    _send({
      'type': 'typing',
      'conversation_id': conversationId,
      'is_typing': isTyping,
    });
  }

  void sendReadReceipt(String messageId, String conversationId) {
    _send({
      'type': 'read',
      'message_id': messageId,
      'conversation_id': conversationId,
    });
  }

  void _send(Map<String, dynamic> payload) {
    if (!_isConnected || _channel == null) return;
    try {
      _channel!.sink.add(jsonEncode(payload));
    } catch (e) {
      AppLog.e('WebSocket send failed', e);
    }
  }

  void disconnect() {
    _manuallyDisconnected = true;
    _attempt = 0;
    _reconnectTimer?.cancel();
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
    _isConnected = false;
  }
}
