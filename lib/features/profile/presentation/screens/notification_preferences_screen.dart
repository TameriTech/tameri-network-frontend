import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

import '../../data/repositories/profile_api.dart';
import '../../data/models/profile_models.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() => _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState extends State<NotificationPreferencesScreen> {
  final ProfileApi _api = ProfileApi();
  bool _isLoading = true;
  bool _isSaving = false;

  // General
  bool _disableAll = true;
  // Types
  bool _newDonationAlerts = true;
  bool _eventsAndActivities = true;
  bool _orphanageUpdates = true;
  // Frequency
  bool _realTime = true;
  bool _daily = true;
  bool _weekly = true;
  // Channels
  bool _smsNotification = true;
  bool _emailNotification = true;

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
          _disableAll = settings.disableAllNotifications;
          _newDonationAlerts = settings.notifyNewDonations;
          _eventsAndActivities = settings.notifyEventsActivities;
          _orphanageUpdates = settings.notifyOrphanageUpdates;
          _realTime = settings.notifyRealTime;
          _daily = settings.notifyDaily;
          _weekly = settings.notifyWeekly;
          _smsNotification = settings.notifyViaSms;
          _emailNotification = settings.notifyViaEmail;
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
          'Notification preferences',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
        : ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          _buildSectionTitle('General notifications'),
          _buildSwitchCard(
            title: 'Disable all notifications',
            iconPath: 'assets/images/notification.png',
            value: _disableAll,
            onChanged: (val) => _updateSetting('disable_all_notifications', val, (v) => _disableAll = v),
          ),
          
          const SizedBox(height: 20),
          _buildSectionTitle('Notification types'),
          _buildSwitchCard(
            title: 'New donation alerts',
            iconPath: 'assets/images/wallet.png',
            value: _newDonationAlerts,
            onChanged: (val) => _updateSetting('notify_new_donations', val, (v) => _newDonationAlerts = v),
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            title: 'Events and activities',
            iconPath: 'assets/images/heart.png',
            value: _eventsAndActivities,
            onChanged: (val) => _updateSetting('notify_events_activities', val, (v) => _eventsAndActivities = v),
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            title: 'Orphanage updates',
            iconPath: 'assets/images/home.png',
            value: _orphanageUpdates,
            onChanged: (val) => _updateSetting('notify_orphanage_updates', val, (v) => _orphanageUpdates = v),
          ),

          const SizedBox(height: 20),
          _buildSectionTitle('Notification Frequency'),
          _buildSwitchCard(
            title: 'Real-time',
            iconPath: 'assets/images/setting-2.png',
            value: _realTime,
            onChanged: (val) => _updateSetting('notify_real_time', val, (v) => _realTime = v),
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            title: 'Daily',
            iconPath: 'assets/images/setting-2.png',
            value: _daily,
            onChanged: (val) => _updateSetting('notify_daily', val, (v) => _daily = v),
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            title: 'Weekly',
            iconPath: 'assets/images/setting-2.png',
            value: _weekly,
            onChanged: (val) => _updateSetting('notify_weekly', val, (v) => _weekly = v),
          ),

          const SizedBox(height: 20),
          _buildSectionTitle('Notification Channels'),
          _buildSwitchCard(
            title: 'SMS notification',
            iconPath: 'assets/images/messages.png',
            value: _smsNotification,
            onChanged: (val) => _updateSetting('notify_via_sms', val, (v) => _smsNotification = v),
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            title: 'Email notification',
            iconPath: 'assets/images/send-2.png',
            value: _emailNotification,
            onChanged: (val) => _updateSetting('notify_via_email', val, (v) => _emailNotification = v),
          ),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
      ),
    );
  }

  Widget _buildSwitchCard({required String title, required String iconPath, required bool value, required ValueChanged<bool> onChanged}) {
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
              Row(
                children: [
                  Image.asset(iconPath, width: 24, height: 24, color: AppColors.primaryBlue),
                  const SizedBox(width: 12),
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                ],
              ),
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
          const Text(
            'Lorem ipsum dolor sit amet consectetur. Venenatis ante consectetur vestibulum sodales a tristique.',
            style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}
