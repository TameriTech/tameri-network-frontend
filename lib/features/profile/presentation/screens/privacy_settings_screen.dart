import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

import '../../data/repositories/profile_api.dart';
import '../../data/models/profile_models.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  final ProfileApi _api = ProfileApi();
  bool _isLoading = true;
  bool _isSaving = false;

  bool _privateAccount = false;
  bool _allowPostView = false;
  bool _locationAccess = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await _api.getMySettings();
      if (mounted) {
        setState(() {
          _privateAccount = settings.privateAccount;
          _allowPostView = settings.allowPostViewVisibility;
          _locationAccess = settings.locationAccess;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load settings: $e')));
      }
    }
  }

  Future<void> _updateSetting(String key, bool value, Function(bool) updateLocal) async {
    setState(() {
      _isSaving = true;
      updateLocal(value);
    });

    try {
      await _api.updateMySettings({key: value});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save setting: $e')));
        setState(() {
          updateLocal(!value); // Revert
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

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
          'Privacy setting',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
        : ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          _buildSwitchCard(
            title: 'Private account',
            value: _privateAccount,
            onChanged: (val) => _updateSetting('private_account', val, (v) => _privateAccount = v),
            description: 'When your account is private, only people you approve can see your posts and profile.',
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            title: 'Allow post view visibility',
            value: _allowPostView,
            onChanged: (val) => _updateSetting('allow_post_view_visibility', val, (v) => _allowPostView = v),
            description: 'Allow others to see when you have viewed their posts or profile.',
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            title: 'Location access',
            value: _locationAccess,
            onChanged: (val) => _updateSetting('location_access', val, (v) => _locationAccess = v),
            description: 'Allow Tameri Network to use your location to find nearby orphanages and tailor your experience.',
          ),
          const SizedBox(height: 16),
          _buildNavigationCard('Control who can see my posts', () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post visibility settings coming soon')));
          }),
          const SizedBox(height: 12),
          _buildNavigationCard('Blocked account', () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Blocked accounts list coming soon')));
          }),
          const SizedBox(height: 12),
          _buildNavigationCard('Read the privacy policy', () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy policy document coming soon')));
          }),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSwitchCard({required String title, required bool value, required ValueChanged<bool> onChanged, required String description}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              Row(
                children: [
                  Text(value ? 'On' : 'Off', style: const TextStyle(fontSize: 14, color: Colors.black)),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 24,
                    width: 44,
                    child: Transform.scale(
                      scale: 0.8,
                      child: CupertinoSwitch(
                        value: value,
                        onChanged: onChanged,
                        activeColor: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
          ),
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
