import 'package:flutter/material.dart';

class RepostBottomSheet extends StatelessWidget {
  const RepostBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
          _buildOption(
            context,
            iconPath: 'assets/images/repeat.png',
            title: 'Repost',
            onTap: () {
              Navigator.pop(context, 'repost');
            },
          ),
          const SizedBox(height: 16),
          _buildOption(
            context,
            iconPath: 'assets/images/edit.png', // Assuming an edit icon exists, fallback to icon if not
            iconData: Icons.edit_outlined,
            title: 'Quote',
            onTap: () {
              Navigator.pop(context, 'quote');
            },
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildOption(
    BuildContext context, {
    String? iconPath,
    IconData? iconData,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          children: [
            if (iconPath != null && iconData == null)
              Image.asset(
                iconPath,
                width: 24,
                height: 24,
                color: Colors.black87,
              )
            else
              Icon(iconData, size: 24, color: Colors.black87),
            const SizedBox(width: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
