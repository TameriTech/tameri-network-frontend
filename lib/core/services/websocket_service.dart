import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../network/api_constants.dart';
import '../storage/secure_storage.dart';
import '../utils/app_logger.dart';

/// A single realtime connection to the websocket-service.
///
/// Every inbound frame is `{ "type": "...", "data": { ... } }`. We flatten it to
/// `{ "type": "...", ...dataFields }` so screens can read `event['conversation_id']`
/// directly instead of digging through `event['data']`.
class WebSocketService with WidgetsBindingObserver {
  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  WebSocketChannel? _channel;
  StreamSubscription? _sub;

  bool _isConnected = false;
  bool _connecting = false;
  bool _manuallyDisconnected = false;
  bool _observerAdded = false;
  int _attempt = 0;
  Timer? _reconnectTimer;

  static const _baseBackoff = Duration(seconds: 2);
  static const _maxBackoff = Duration(seconds: 60);

  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final _typingController = StreamController<Map<String, dynamic>>.broadcast();
  final _notificationController = StreamController<Map<String, dynamic>>.broadcast();
  final _presenceController = StreamController<Map<String, dynamic>>.broadcast();
  final _postController = StreamController<Map<String, dynamic>>.broadcast();
  final _walletController = StreamController<Map<String, dynamic>>.broadcast();
  final _verificationController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;
  Stream<Map<String, dynamic>> get typingStream => _typingController.stream;
  Stream<Map<String, dynamic>> get notificationStream => _notificationController.stream;
  Stream<Map<String, dynamic>> get presenceStream => _presenceController.stream;
  Stream<Map<String, dynamic>> get postStream => _postController.stream;
  Stream<Map<String, dynamic>> get walletStream => _walletController.stream;
  Stream<Map<String, dynamic>> get verificationStream => _verificationController.stream;

  bool get isConnected => _isConnected;

  /// Register once (from main) so the socket comes back when the app resumes.
  void init() {
    if (_observerAdded) return;
    WidgetsBinding.instance.addObserver(this);
    _observerAdded = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isConnected) {
      connect();
    }
  }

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

      // Token in the query string: the backend reads it from Query(...). Move to
      // a post-connect auth frame once the backend supports it.
      final channel = WebSocketChannel.connect(
        Uri.parse('${ApiConstants.wsUrl}/ws?token=$token'),
      );
      await channel.ready;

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

    final delayMs = (_baseBackoff.inMilliseconds * (1 << _attempt))
        .clamp(0, _maxBackoff.inMilliseconds);
    _attempt = (_attempt + 1).clamp(0, 10);

    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () async {
      if (_manuallyDisconnected || _isConnected) return;
      if (await SecureStorage.getToken() == null) return;
      await connect();
    });
  }

  void _handleIncomingMessage(Map<String, dynamic> raw) {
    final type = raw['type'] as String?;
    if (type == null) return;

    final data = raw['data'];
    final event = <String, dynamic>{
      'type': type,
      if (data is Map<String, dynamic>) ...data,
    };

    switch (type) {
      case 'new_message':
      case 'message_read':
      case 'message_edited':
      case 'message_deleted':
        _messageController.add(event);
        break;
      case 'typing':
        _typingController.add(event);
        break;
      case 'notification':
        _notificationController.add(event);
        break;
      case 'post_liked':
      case 'post_commented':
      case 'post_reposted':
        _postController.add(event);
        break;
      case 'wallet_updated':
        _walletController.add(event);
        break;
      case 'verification_status':
        _verificationController.add(event);
        break;
      case 'online':
      case 'offline':
        _presenceController.add(event);
        break;
      default:
        AppLog.d('WebSocket: unhandled type "$type"');
    }
  }

  void sendTyping(String conversationId, String recipientId, bool isTyping) {
    _send({
      'type': 'typing',
      'conversation_id': conversationId,
      'recipient_id': recipientId,
      'is_typing': isTyping,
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
