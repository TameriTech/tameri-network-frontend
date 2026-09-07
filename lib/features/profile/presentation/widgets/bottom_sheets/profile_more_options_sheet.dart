import 'package:flutter/material.dart';
import '../../screens/settings_screen.dart';
import '../../../../../core/storage/secure_storage.dart';
import '../../../../auth/presentation/screens/signin_screen.dart';
import 'switch_account_sheet.dart';
import '../../../../../core/services/websocket_service.dart';

class ProfileMoreOptionsSheet extends StatefulWidget {
  final bool isOwner;

  const ProfileMoreOptionsSheet({super.key, required this.isOwner});

  @override
  State<ProfileMoreOptionsSheet> createState() => _ProfileMoreOptionsSheetState();
}

class _ProfileMoreOptionsSheetState extends State<ProfileMoreOptionsSheet> {
  int _savedAccountsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedAccounts();
  }

  Future<void> _loadSavedAccounts() async {
    final accounts = await SecureStorage.getSavedAccounts();
    if (mounted) {
      setState(() {
        _savedAccountsCount = accounts.length;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFE8ECF4),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'More options',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF7F8F9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 16, color: Color(0xFF757575)),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 40),
          ),
          if (widget.isOwner) ...[
            _buildOption(Icons.grid_view_rounded, 'Dashboard'),
            _buildOption(Icons.add_circle_outline, 'Create needs'),
            _buildOption(Icons.share_outlined, 'Share profile'),
            _buildOption(Icons.info_outline, 'About this profile'),
            if (_savedAccountsCount >= 2)
              _buildOption(Icons.swap_horiz_rounded, 'Switch account', onTap: () {
                Navigator.pop(context); // Close more options sheet
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const SwitchAccountSheet(),
                );
              }),
            _buildOption(Icons.settings_outlined, 'Settings', onTap: () {
              Navigator.pop(context); // Close bottom sheet
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            }),
            const Divider(height: 32),
            _buildOption(Icons.logout_rounded, 'Logout', color: Colors.red, onTap: () async {
              WebSocketService().disconnect();
              await SecureStorage.clearAll();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const SignInScreen()),
                  (route) => false,
                );
              }
            }),
          ] else ...[
            _buildOption(Icons.send_outlined, 'Send profile in a message'),
            _buildOption(Icons.share_outlined, 'Share profile'),
            _buildOption(Icons.report_problem_outlined, 'Report profile'),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildOption(IconData icon, String label, {Color? color, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap ?? () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color ?? const Color(0xFF757575)),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(fontSize: 16, color: color ?? Colors.black, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
