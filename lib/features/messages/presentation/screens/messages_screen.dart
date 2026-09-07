import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';
import '../../../../core/services/message_service.dart';
import '../../../../core/storage/secure_storage.dart';
import 'dart:async';
import '../../../../core/services/websocket_service.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final MessageService _messageService = MessageService();
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Read', 'Unread', 'Pins', 'Archived'];
  
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = true;
  String? _currentProfileId;
  StreamSubscription? _messageSub;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    
    _messageSub = WebSocketService().messageStream.listen((data) {
      if (!mounted) return;
      if (data['type'] == 'new_message' || data['type'] == 'message_read' || data['type'] == 'message_edited' || data['type'] == 'message_deleted') {
        _loadConversations();
      }
    });
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    super.dispose();
  }

  Future<void> _loadConversations() async {
    _currentProfileId = await SecureStorage.getProfileId();
    if (_currentProfileId == null) return;
    
    try {
      final conversations = await _messageService.getConversations();
      if (mounted) {
        setState(() {
          _conversations = conversations;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching conversations: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatTimeAgo(String? dateTimeString) {
    if (dateTimeString == null) return '';
    final dateTime = DateTime.tryParse(dateTimeString);
    if (dateTime == null) return '';
    
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }

  bool _isArchived(Map<String, dynamic> c) {
    if (_currentProfileId == null) return false;
    final participants = c['participants'] as List<dynamic>? ?? [];
    final me = participants.firstWhere((p) => p['profile_id'] == _currentProfileId, orElse: () => null);
    return me != null && me['is_archived'] == true;
  }

  bool _isPinned(Map<String, dynamic> c) {
    if (_currentProfileId == null) return false;
    final participants = c['participants'] as List<dynamic>? ?? [];
    final me = participants.firstWhere((p) => p['profile_id'] == _currentProfileId, orElse: () => null);
    return me != null && me['is_pinned'] == true;
  }

  List<Map<String, dynamic>> get _filteredConversations {
    if (_selectedFilter == 'Archived') {
      return _conversations.where((c) => _isArchived(c)).toList();
    }
    
    // For all other filters, exclude archived conversations
    final activeConversations = _conversations.where((c) => !_isArchived(c)).toList();

    if (_selectedFilter == 'All') return activeConversations;
    if (_selectedFilter == 'Pins') {
      return activeConversations.where((c) => _isPinned(c)).toList();
    }
    if (_selectedFilter == 'Unread') {
      return activeConversations.where((c) => (c['unread_count'] ?? 0) > 0).toList();
    }
    if (_selectedFilter == 'Read') {
      return activeConversations.where((c) => (c['unread_count'] ?? 0) == 0).toList();
    }
    return activeConversations;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8F9),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.grey, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Messages',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: const [
          UniversalAppBarActions(showMessages: false),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchBar(),
          _buildFilterChips(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadConversations,
              color: AppColors.primaryBlue,
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
                : _filteredConversations.isEmpty 
                  ? _buildEmptyState() 
                  : _buildMessageList(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.primaryBlue,
        elevation: 4,
        child: const Icon(Icons.chat_bubble_outline, color: Colors.white),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: Colors.grey),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search messages',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 50,
            height: 50,
            decoration: const BoxDecoration(
              color: AppColors.primaryBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.search, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filters.map((filter) {
            final isSelected = _selectedFilter == filter;
            return Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: GestureDetector(
                onTap: () => setState(() => _selectedFilter = filter),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primaryBlue : const Color(0xFFCDE2FB),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    filter,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.primaryBlue.withOpacity(0.6),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildMessageList() {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      itemCount: _filteredConversations.length,
      separatorBuilder: (context, index) => const Divider(color: Color(0xFFEEEEEE), height: 1),
      itemBuilder: (context, index) {
        final conversation = _filteredConversations[index];
        
        final participants = conversation['participants'] as List<dynamic>? ?? [];
        final otherParticipant = participants.firstWhere(
          (p) => p['profile_id'] != _currentProfileId, 
          orElse: () => participants.isNotEmpty ? participants[0] : null
        );
        
        final profileInfo = otherParticipant?['profile_info'];
        final name = profileInfo?['name'] ?? 'Unknown User';
        final avatarUrl = profileInfo?['avatar_url'];
        final isOrphanage = profileInfo?['profile_type'] == 'orphanage';
        
        final latestMessage = conversation['latest_message'];
        final messageContent = latestMessage?['content'] ?? (latestMessage?['media_object_name'] != null ? 'Sent an attachment' : 'No messages yet');
        
        final unreadCount = conversation['unread_count'] ?? 0;
        final isPinned = _isPinned(conversation);
        final isArchived = _isArchived(conversation);
        final time = _formatTimeAgo(conversation['last_message_at']);

        return GestureDetector(
          onTap: () {
            // Need to pass the other user's profile info to ChatScreen
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(
                  otherProfileId: conversation['other_profile_id'] ?? '',
                  otherProfileName: conversation['other_profile_name'] ?? 'User',
                  otherProfileAvatarUrl: conversation['other_profile_avatar'],
                  conversationId: conversation['id'],
                ),
              ),
            ).then((_) => _loadConversations()); // reload on return
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: avatarUrl != null 
                          ? CachedNetworkImageProvider(avatarUrl) 
                          : const AssetImage('assets/images/logo.png') as ImageProvider,
                    ),
                    if (isOrphanage)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: Image.asset('assets/images/tick-circle.png', width: 16, height: 16),
                        ),
                      )
                    else
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                time,
                                style: const TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _showOptionsBottomSheet(context, conversation['id'], isPinned, isArchived),
                                child: Image.asset('assets/images/more.png', width: 20, height: 20, color: Colors.grey),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              messageContent,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: unreadCount > 0 ? Colors.black87 : Colors.grey, 
                                fontSize: 14,
                                fontWeight: unreadCount > 0 ? FontWeight.w600 : FontWeight.normal
                              ),
                            ),
                          ),
                          if (unreadCount > 0)
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: AppColors.accentOrange,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                unreadCount.toString(),
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            )
                          else if (isPinned)
                            Image.asset('assets/images/Pin.png', width: 16, height: 16, color: Colors.grey),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chat_bubble_outline, color: Colors.grey, size: 40),
                ),
                const SizedBox(height: 24),
                const Text(
                  'No messages yet',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'When you connect with orphanages or other users, your conversations will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showOptionsBottomSheet(BuildContext context, String conversationId, bool isPinned, bool isArchived) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => OptionsMessagesSheet(
        conversationId: conversationId,
        isPinned: isPinned,
        isArchived: isArchived,
        onRefresh: _loadConversations,
      ),
    );
  }
}

class OptionsMessagesSheet extends StatelessWidget {
  final String conversationId;
  final bool isPinned;
  final bool isArchived;
  final VoidCallback onRefresh;

  const OptionsMessagesSheet({
    super.key,
    required this.conversationId,
    required this.isPinned,
    required this.isArchived,
    required this.onRefresh,
  });

  Future<void> _handleAction(BuildContext context, String action) async {
    final service = MessageService();
    try {
      if (action == 'read') {
        await service.markMessagesAsRead(conversationId);
      } else if (action == 'pin') {
        // Backend handles both pin and unpin through the same pin logic (or we can just pin it)
        await service.pinConversation(conversationId, isPinned: isPinned);
      } else if (action == 'archive') {
        await service.archiveConversation(conversationId);
      } else if (action == 'unarchive') {
        await service.unarchiveConversation(conversationId);
      }
      
      if (context.mounted) {
        Navigator.pop(context);
        onRefresh();
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to perform action')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Options messages',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(6)),
                        child: const Icon(Icons.close, size: 16, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                GestureDetector(
                  onTap: () => _handleAction(context, 'read'),
                  child: _buildOption(Icons.radio_button_checked, 'Mark as read', Colors.black),
                ),
                const SizedBox(height: 24),
                _buildOption(Icons.flag_outlined, 'Report a conversation', Colors.black),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => _handleAction(context, 'pin'),
                  child: Row(
                    children: [
                      Image.asset('assets/images/Pin.png', width: 24, height: 24, color: isPinned ? AppColors.primaryBlue : Colors.grey),
                      const SizedBox(width: 16),
                      Text(isPinned ? 'Unpin conversation' : 'Pin conversation', style: TextStyle(color: isPinned ? AppColors.primaryBlue : Colors.black, fontSize: 16, fontWeight: FontWeight.w400)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => _handleAction(context, isArchived ? 'unarchive' : 'archive'),
                  child: _buildOption(isArchived ? Icons.unarchive_outlined : Icons.archive_outlined, isArchived ? 'Unarchive conversation' : 'Archive conversation', Colors.black),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(IconData icon, String label, Color color) {
    return Row(
      children: [
        Icon(icon, color: color == Colors.red ? Colors.red[300] : Colors.grey, size: 24),
        const SizedBox(width: 16),
        Text(label, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w400)),
      ],
    );
  }
}
