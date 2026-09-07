import 'package:flutter/material.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';

class SupportInformationScreen extends StatelessWidget {
  const SupportInformationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8F9),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Support and information',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: const [
          UniversalAppBarActions(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          _buildNavigationCard('Help Center', () {}),
          const SizedBox(height: 12),
          _buildNavigationCard('Contact Us', () {}),
          const SizedBox(height: 12),
          _buildNavigationCard('Terms of Service', () {}),
          const SizedBox(height: 12),
          _buildNavigationCard('Privacy Policy', () {}),
          const SizedBox(height: 12),
          _buildNavigationCard('About Tameri Network', () {}),
        ],
      ),
    );
  }

  Widget _buildNavigationCard(String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
