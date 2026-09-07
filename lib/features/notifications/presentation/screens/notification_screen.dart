import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

import '../../../messages/presentation/screens/messages_screen.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/services/websocket_service.dart';
import 'dart:async';
import 'package:intl/intl.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final NotificationService _notificationService = NotificationService();
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Read', 'Unread'];
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  late final StreamSubscription<Map<String, dynamic>> _wsSub;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
    _wsSub = WebSocketService().notificationStream.listen((event) {
      if (mounted) {
        _fetchNotifications();
      }
    });
  }

  @override
  void dispose() {
    _wsSub.cancel();
    super.dispose();
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    final notifications = await _notificationService.getNotifications();
    setState(() {
      _notifications = notifications;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: const [
          UniversalAppBarActions(showNotifications: false),
        ],
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchNotifications,
              color: AppColors.primaryBlue,
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
                : _notifications.isEmpty 
                  ? _buildEmptyState()
                  : _buildNotificationList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      children: [
        const SizedBox(height: 100),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No notifications yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationList() {
    // Basic grouping by date
    Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var notif in _notifications) {
      if (_selectedFilter == 'Read' && notif['is_seen'] != true) continue;
      if (_selectedFilter == 'Unread' && notif['is_seen'] == true) continue;
      // Note: Backend might not return archived by default unless we query for it, but skipping for now
      
      final dt = DateTime.parse(notif['created_at']);
      final dateStr = DateFormat('dd MMM. yyyy').format(dt);
      grouped.putIfAbsent(dateStr, () => []).add(notif);
    }

    if (grouped.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: grouped.length,
      itemBuilder: (context, index) {
        String date = grouped.keys.elementAt(index);
        List<Map<String, dynamic>> items = grouped[date]!;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(date),
            ...items.map((item) => _buildNotificationItem(
              id: item['id'],
              name: 'Tameri Network', // Backend should ideally provide trigger profile name, using placeholder or content parsing if needed
              message: item['content'] ?? '',
              time: _formatTimeAgo(DateTime.parse(item['created_at'])),
              isUnread: !(item['is_seen'] ?? true),
              isInitials: true,
              postId: item['post_id'],
            )).toList(),
          ],
        );
      },
    );
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }



  Widget _buildFilterChips() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = _selectedFilter == filter;
          return Center(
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
                    color: isSelected ? Colors.white : AppColors.primaryBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              date,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }

  Widget _buildNotificationItem({
    required String id,
    required String name,

    required String message,
    required String time,
    bool isUnread = false,
    bool isInitials = false,
    String? postId,
  }) {
    return Dismissible(
      key: Key(id),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) async {
        await _notificationService.deleteNotification(id);
        setState(() {
          _notifications.removeWhere((n) => n['id'] == id);
        });
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: GestureDetector(
        onTap: () async {
          if (isUnread) {
            await _notificationService.markAsRead(id);
            _fetchNotifications();
          }
          if (postId != null && postId.isNotEmpty) {
            // Optional: navigate to the post using the ID
            // Navigator.push(...)
          }
        },
        child: Container(
          color: isUnread ? const Color(0xFFE3F2FD) : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
          children: [
            if (isUnread)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 12),
                decoration: const BoxDecoration(
                  color: AppColors.primaryBlue,
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(width: 20),
            Stack(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: isInitials ? AppColors.primaryBlue : Colors.grey[200],
                  backgroundImage: isInitials ? null : const AssetImage('assets/images/profile.jpg'),
                  child: isInitials 
                    ? const Text('MR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                    : null,
                ),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _showOptions(String id, String name, bool isUnread) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => NotificationOptionsSheet(
        id: id,
        name: name,
        isUnread: isUnread,
        onMarkAsRead: () async {
          await _notificationService.markAsRead(id);
          _fetchNotifications();
          if (mounted) Navigator.pop(context);
        },
        onArchive: () async {
          await _notificationService.archiveNotification(id);
          _fetchNotifications();
          if (mounted) Navigator.pop(context);
        },
        onDelete: () async {
          await _notificationService.deleteNotification(id);
          _fetchNotifications();
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }
}

class NotificationOptionsSheet extends StatefulWidget {
  final String id;
  final String name;
  final bool isUnread;
  final VoidCallback onMarkAsRead;
  final VoidCallback onArchive;
  final VoidCallback onDelete;
  
  const NotificationOptionsSheet({
    super.key, 
    required this.id,
    required this.name,
    required this.isUnread,
    required this.onMarkAsRead,
    required this.onArchive,
    required this.onDelete,
  });

  @override
  State<NotificationOptionsSheet> createState() => _NotificationOptionsSheetState();
}

class _NotificationOptionsSheetState extends State<NotificationOptionsSheet> {
  late bool _isMarkedAsRead;

  @override
  void initState() {
    super.initState();
    _isMarkedAsRead = !widget.isUnread;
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
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.grey[200], shape: BoxShape.circle),
                        child: const Icon(Icons.close, size: 16, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
                const CircleAvatar(
                  radius: 40,
                  backgroundImage: AssetImage('assets/images/profile.jpg'),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cake_outlined, size: 16, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    const Text('December 22, 2024', style: TextStyle(color: Colors.grey)),
                    const SizedBox(width: 16),
                    Icon(Icons.location_on_outlined, size: 16, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    const Text('Yaoundé, Cameroun', style: TextStyle(color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 8),
                _buildMarkAsReadToggle(),
                const SizedBox(height: 8),
                _buildOption(Icons.bookmark_outline, 'Archive', Colors.black, widget.onArchive),
                _buildOption(Icons.delete_outline, 'Delete', Colors.red, widget.onDelete),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkAsReadToggle() {
    return GestureDetector(
      onTap: widget.onMarkAsRead,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _isMarkedAsRead ? const Color(0xFFE3F2FD) : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          children: [
            Icon(
              _isMarkedAsRead ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: _isMarkedAsRead ? AppColors.primaryBlue : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 16),
            Text(
              'Mark as read',
              style: TextStyle(
                color: _isMarkedAsRead ? AppColors.primaryBlue : Colors.black,
                fontWeight: FontWeight.w500,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: color == Colors.red ? Colors.red[200] : Colors.grey),
      title: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w500)),
      onTap: onTap,
    );
  }
}
