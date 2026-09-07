import 'dart:async';

import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../../features/messages/presentation/screens/messages_screen.dart';
import '../../features/notifications/presentation/screens/notification_screen.dart';

import '../services/notification_service.dart';
import '../services/websocket_service.dart';

class UniversalAppBarActions extends StatefulWidget {
  final String? notificationCount; // Kept for backward compatibility, but overrides with real count if possible
  final String? messageCount;
  final bool showNotifications;
  final bool showMessages;

  const UniversalAppBarActions({
    super.key,
    this.notificationCount,
    this.messageCount,
    this.showNotifications = true,
    this.showMessages = true,
  });

  @override
  State<UniversalAppBarActions> createState() => _UniversalAppBarActionsState();
}

class _UniversalAppBarActionsState extends State<UniversalAppBarActions> {
  final NotificationService _notificationService = NotificationService();
  String? _realNotificationCount;
  StreamSubscription? _wsSub;

  @override
  void initState() {
    super.initState();
    _fetchUnreadCount();
    if (widget.showNotifications) {
      _wsSub = WebSocketService().notificationStream.listen((_) => _fetchUnreadCount());
    }
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    super.dispose();
  }

  Future<void> _fetchUnreadCount() async {
    if (!widget.showNotifications) return;
    final count = await _notificationService.getUnreadCount();
    if (mounted) {
      setState(() {
        _realNotificationCount = count > 0 ? count.toString() : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayNotificationCount = _realNotificationCount ?? widget.notificationCount;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showNotifications)
          _buildActionIcon(
            context,
            'assets/images/notification.png',
            displayNotificationCount,
            () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationScreen()),
              );
              _fetchUnreadCount();
            },
          ),
        if (widget.showNotifications && widget.showMessages) const SizedBox(width: 12),
        if (widget.showMessages)
          _buildActionIcon(
            context,
            'assets/images/messages.png',
            widget.messageCount,

            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MessagesScreen()),
              );
            },
          ),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildActionIcon(BuildContext context, String assetPath, String? count, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Image.asset(assetPath, width: 24, height: 24, color: const Color(0xFFA0A0A0)),
          if (count != null)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                decoration: BoxDecoration(
                  color: AppColors.accentOrange,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    count,
                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
