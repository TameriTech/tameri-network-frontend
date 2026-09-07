import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../network/api_constants.dart';
import '../storage/secure_storage.dart';

class WebSocketService {
  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  WebSocketChannel? _channel;
  bool _isConnected = false;
  Timer? _reconnectTimer;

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

  Future<void> connect() async {
    if (_isConnected) return;

    final token = await SecureStorage.getToken();
    if (token == null) {
      debugPrint("WebSocket: Cannot connect without token");
      return;
    }

    try {
      final wsUrl = '${ApiConstants.wsUrl}/ws?token=$token';
      debugPrint("WebSocket connecting to $wsUrl");
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      
      _isConnected = true;

      _channel!.stream.listen(
        (data) {
          try {
            final Map<String, dynamic> message = jsonDecode(data);
            _handleIncomingMessage(message);
          } catch (e) {
            debugPrint("WebSocket parse error: $e");
          }
        },
        onDone: () {
          debugPrint("WebSocket disconnected");
          _isConnected = false;
          _reconnect();
        },
        onError: (error) {
          debugPrint("WebSocket error: $error");
          _isConnected = false;
        },
      );
    } catch (e) {
      debugPrint("WebSocket connection failed: $e");
      _isConnected = false;
      _reconnect();
    }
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
        debugPrint("WebSocket: Unhandled message type: $type");
    }
  }

  void sendTypingIndicator(String conversationId, bool isTyping) {
    if (!_isConnected || _channel == null) return;
    
    final payload = {
      'type': 'typing',
      'conversation_id': conversationId,
      'is_typing': isTyping,
    };
    
    _channel!.sink.add(jsonEncode(payload));
  }

  void sendReadReceipt(String messageId, String conversationId) {
    if (!_isConnected || _channel == null) return;
    
    final payload = {
      'type': 'read',
      'message_id': messageId,
      'conversation_id': conversationId,
    };
    
    _channel!.sink.add(jsonEncode(payload));
  }

  void _reconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (!_isConnected) connect();
    });
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    if (_channel != null) {
      _channel!.sink.close();
      _isConnected = false;
    }
  }
}
