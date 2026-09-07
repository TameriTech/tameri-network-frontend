import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';

class ShareBottomSheet extends StatefulWidget {
  const ShareBottomSheet({super.key});

  @override
  State<ShareBottomSheet> createState() => _ShareBottomSheetState();
}

class _ShareBottomSheetState extends State<ShareBottomSheet> {
  final List<Map<String, dynamic>> _friends = [
    {'name': 'Sarah J.', 'avatar': 'assets/images/profile.jpg'},
    {'name': 'Mike Ross', 'avatar': 'assets/images/logo.png'},
    {'name': 'Anna Doe', 'avatar': 'assets/images/profile.jpg'},
    {'name': 'Chris P.', 'avatar': 'assets/images/logo.png'},
    {'name': 'Emma W.', 'avatar': 'assets/images/profile.jpg'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.65,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(20),
              ),
              child: const TextField(
                decoration: InputDecoration(
                  hintText: 'Search people to share with...',
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          
          // Friends list
          SizedBox(
            height: 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _friends.length,
              itemBuilder: (context, index) {
                final friend = _friends[index];
                return _buildFriendItem(friend['name'], friend['avatar']);
              },
            ),
          ),
          
          const Divider(height: 24, color: Color(0xFFEEEEEE)),
          
          // Social sharing apps
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildAppIcon(Icons.link, 'Copy link', Colors.black, Colors.grey[200]!, () => Navigator.pop(context, 'copy')),
                _buildAppIcon(Icons.wechat, 'WhatsApp', Colors.white, const Color(0xFF25D366), () => Navigator.pop(context, 'whatsapp')),
                _buildAppIcon(Icons.facebook, 'Facebook', Colors.white, const Color(0xFF1877F2), () => Navigator.pop(context, 'facebook')),
                _buildAppIcon(Icons.sms, 'SMS', Colors.white, Colors.green, () => Navigator.pop(context, 'sms')),
                _buildAppIcon(Icons.more_horiz, 'More', Colors.black, Colors.grey[200]!, () => Navigator.pop(context, 'more')),
              ],
            ),
          ),
          
          const Divider(height: 24, color: Color(0xFFEEEEEE)),
          
          // Post actions
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildActionItem(Icons.bookmark_border, 'Save post'),
                _buildActionItem(Icons.hide_source, 'Hide post'),
                _buildActionItem(Icons.report_gmailerrorred, 'Report post', color: Colors.red),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendItem(String name, String avatar) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context, 'send_$name');
      },
      child: Container(
        width: 72,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundImage: AssetImage(avatar),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(Icons.send, color: Colors.white, size: 8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppIcon(IconData icon, String label, Color iconColor, Color bgColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem(IconData icon, String label, {Color color = Colors.black87}) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

