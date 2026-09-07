import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/message_service.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/app_logger.dart';
import 'dart:async';
import '../../../../core/services/websocket_service.dart';

class ChatScreen extends StatefulWidget {
  final String? conversationId;
  final String otherProfileId;
  final String otherProfileName;
  final String? otherProfileAvatarUrl;

  const ChatScreen({
    super.key,
    this.conversationId,
    required this.otherProfileId,
    required this.otherProfileName,
    this.otherProfileAvatarUrl,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final MessageService _messageService = MessageService();

  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  bool _isTyping = false;
  bool _otherTyping = false;
  bool _otherOnline = false;
  String? _currentProfileId;
  String? _conversationId;
  StreamSubscription? _messageSub;
  StreamSubscription? _typingSub;
  StreamSubscription? _presenceSub;
  Timer? _typingClearTimer;

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    _messageController.addListener(() {
      final isTypingNow = _messageController.text.isNotEmpty;
      if (_isTyping != isTypingNow) {
        setState(() => _isTyping = isTypingNow);
        if (_conversationId != null) {
          WebSocketService().sendTyping(_conversationId!, widget.otherProfileId, isTypingNow);
        }
      }
    });

    _messageSub = WebSocketService().messageStream.listen((event) {
      if (!mounted) return;
      final isThisConversation = event['conversation_id'] == _conversationId;
      if (!isThisConversation) return;
      if (event['type'] == 'new_message' && event['sender_profile_id'] != _currentProfileId) {
        setState(() => _otherTyping = false);
        _loadMessages(); // refetch - the event is just a trigger
        _messageService.markMessagesAsRead(_conversationId!);
      }
    });

    _typingSub = WebSocketService().typingStream.listen((event) {
      if (!mounted) return;
      if (event['conversation_id'] != _conversationId) return;
      if (event['profile_id'] == _currentProfileId) return;
      final isTyping = event['is_typing'] == true;
      setState(() => _otherTyping = isTyping);
      _typingClearTimer?.cancel();
      if (isTyping) {
        _typingClearTimer = Timer(const Duration(seconds: 5), () {
          if (mounted) setState(() => _otherTyping = false);
        });
      }
    });

    _presenceSub = WebSocketService().presenceStream.listen((event) {
      if (!mounted) return;
      if (event['profile_id'] == widget.otherProfileId) {
        setState(() => _otherOnline = event['is_online'] == true || event['type'] == 'online');
      }
    });

    _loadMessages();
    _refreshPresence();
  }

  Future<void> _refreshPresence() async {
    try {
      final res = await ApiClient().dio.get('/ws/online/${widget.otherProfileId}');
      if (mounted && res.data is Map) {
        setState(() => _otherOnline = res.data['is_online'] == true);
      }
    } catch (e) {
      AppLog.d('presence check failed: $e');
    }
  }

  Future<void> _loadMessages() async {
    _currentProfileId = await SecureStorage.getProfileId();
    if (_conversationId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final messages = await _messageService.getMessages(_conversationId!);
      if (mounted) {
        setState(() {
          _messages = messages;
          _isLoading = false;
        });
        
        // Mark as read when opening
        _messageService.markMessagesAsRead(_conversationId!);

        // Scroll to bottom after render
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading messages: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;
    
    final text = _messageController.text.trim();
    _messageController.clear();
    
    // Optimistic UI
    setState(() {
      _messages.add({
        'id': 'temp_${DateTime.now().millisecondsSinceEpoch}',
        'content': text,
        'sender_profile_id': _currentProfileId,
        'created_at': DateTime.now().toIso8601String(),
      });
      _isTyping = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    try {
      final response = await _messageService.sendMessage(
        recipientProfileId: widget.otherProfileId,
        content: text,
      );
      
      // If this was the first message, we now have a conversation ID
      if (_conversationId == null) {
        _conversationId = response['conversation_id'];
      }
      
      // Reload to get actual DB generated ID and timestamps
      _loadMessages();
    } catch (e) {
      debugPrint('Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send message')),
      );
    }
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    _typingSub?.cancel();
    _presenceSub?.cancel();
    _typingClearTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showAttachmentMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAttachmentOption(Icons.image, 'Image', Colors.purple),
                _buildAttachmentOption(Icons.videocam, 'Video', Colors.red),
                _buildAttachmentOption(Icons.insert_drive_file, 'Document', Colors.orange),
                _buildAttachmentOption(Icons.location_on, 'Location', Colors.green),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentOption(IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Selected $label')));
      },
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87)),
        ],
      ),
    );
  }

  String _formatTime(String? dateTimeString) {
    if (dateTimeString == null) return '';
    final dt = DateTime.tryParse(dateTimeString);
    if (dt == null) return '';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.otherProfileName,
              style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (_otherTyping)
              const Text('typing…', style: TextStyle(color: AppColors.primaryBlue, fontSize: 12))
            else if (_otherOnline)
              const Text('Online', style: TextStyle(color: Colors.green, fontSize: 12)),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.black),
            onSelected: (value) async {
              if (value == 'block') {
                try {
                  await _messageService.blockUser(widget.otherProfileId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('User blocked successfully')),
                    );
                    Navigator.pop(context);
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Failed to block user')),
                    );
                  }
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'block',
                child: Row(
                  children: [
                    Icon(Icons.block, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Block User', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
                : _messages.isEmpty
                    ? const Center(child: Text("No messages yet. Say hi!", style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16.0),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = msg['sender_profile_id'] == _currentProfileId;
                          final timeStr = _formatTime(msg['created_at']);
                          final content = msg['content'] ?? (msg['media_object_name'] != null ? 'Attached Media' : '');

                          if (isMe) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 24.0),
                              child: _buildOutgoingMessage(message: content, time: timeStr),
                            );
                          } else {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 24.0),
                              child: _buildIncomingMessage(message: content, time: timeStr),
                            );
                          }
                        },
                      ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildIncomingMessage({required String message, required String time}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.grey[200],
              backgroundImage: widget.otherProfileAvatarUrl != null
                  ? CachedNetworkImageProvider(widget.otherProfileAvatarUrl!)
                  : const AssetImage('assets/images/logo.png') as ImageProvider,
            ),
            if (_otherOnline)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFDFEFFF), // Light blue from image
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                time,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 48), // Space on the right for incoming
      ],
    );
  }

  Widget _buildOutgoingMessage({required String message, required String time}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: 48), // Space on the left for outgoing
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue, // Solid blue from image
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                time,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _showAttachmentMenu(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                child: const Icon(Icons.add, color: AppColors.primaryBlue, size: 28),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F8F9),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: const InputDecoration(
                    hintText: 'Type your message...',
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                if (_isTyping) {
                  _sendMessage();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Voice note feature coming soon')),
                  );
                }
              },
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isTyping ? Icons.send : Icons.mic,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
