import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'notification_preferences_screen.dart';
import 'privacy_settings_screen.dart';
import 'display_language_screen.dart';
import 'support_information_screen.dart';
import '../../../donation/presentation/screens/payment_method_screen.dart';
import '../../../messages/presentation/screens/messages_screen.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: const [
          UniversalAppBarActions(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        children: [
          _buildSettingsItem(
            context,
            iconPath: 'assets/images/notification.png',
            label: 'Notification preferences',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationPreferencesScreen()),
              );
            },
          ),
          _buildSettingsItem(
            context,
            iconPath: 'assets/images/location.png', // Or another privacy icon
            label: 'Privacy settings',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PrivacySettingsScreen()),
              );
            },
          ),
          _buildSettingsItem(
            context,
            icon: Icons.language, // Using material icon as placeholder
            label: 'Display and language settings',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DisplayLanguageScreen()),
              );
            },
          ),
          _buildSettingsItem(
            context,
            iconPath: 'assets/images/wallet.png',
            label: 'Payment options',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PaymentMethodScreen()),
              );
            },
          ),
          _buildSettingsItem(
            context,
            iconPath: 'assets/images/information.png',
            label: 'Support and information',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SupportInformationScreen()),
              );
            },
          ),
          const SizedBox(height: 10),
          _buildSettingsItem(
            context,
            icon: Icons.logout,
            label: 'Log out',
            isDestructive: true,
            onTap: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem(BuildContext context, {String? iconPath, IconData? icon, required String label, bool isDestructive = false, required VoidCallback onTap}) {
    final color = isDestructive ? Colors.red : Colors.grey[700];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            if (iconPath != null)
              Image.asset(iconPath, width: 20, height: 20, color: color)
            else if (icon != null)
              Icon(icon, size: 20, color: color),
            const SizedBox(width: 20),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: color,
                fontWeight: isDestructive ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }


}
