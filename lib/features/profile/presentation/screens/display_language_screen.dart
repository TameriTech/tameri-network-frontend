import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';

import '../../data/repositories/profile_api.dart';
import '../../data/models/profile_models.dart';

class DisplayLanguageScreen extends StatefulWidget {
  const DisplayLanguageScreen({super.key});

  @override
  State<DisplayLanguageScreen> createState() => _DisplayLanguageScreenState();
}

class _DisplayLanguageScreenState extends State<DisplayLanguageScreen> {
  final ProfileApi _api = ProfileApi();
  bool _isLoading = true;
  bool _isSaving = false;

  bool _darkMode = false;
  String _selectedLanguage = 'English';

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
          _darkMode = settings.darkMode;
          _selectedLanguage = settings.language;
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

  Future<void> _updateSetting(String key, dynamic value, Function() updateLocal) async {
    setState(() {
      _isSaving = true;
      updateLocal();
    });

    try {
      await _api.updateMySettings({key: value});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save setting: $e')));
        // We'd ideally revert here, but for language it's a bit more complex. 
        // A simple refresh will suffice for now:
        _loadSettings();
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
          'Display and Language',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: const [
          UniversalAppBarActions(),
        ],
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
        : ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          _buildSwitchCard(
            title: 'Dark Mode',
            value: _darkMode,
            onChanged: (val) => _updateSetting('dark_mode', val, () => _darkMode = val),
            description: 'Switch between light and dark themes.',
          ),
          const SizedBox(height: 12),
          _buildNavigationCard(
            'Language',
            _selectedLanguage,
            () {
              // Show language picker
            },
          ),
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

  Widget _buildNavigationCard(String title, String subtitle, VoidCallback onTap) {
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
            Row(
              children: [
                Text(subtitle, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
