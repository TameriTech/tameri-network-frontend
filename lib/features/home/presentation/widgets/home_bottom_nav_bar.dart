import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/api_client.dart';

class HomeBottomNavBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;

  const HomeBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<HomeBottomNavBar> createState() => _HomeBottomNavBarState();
}

class _HomeBottomNavBarState extends State<HomeBottomNavBar> {
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    _loadProfileAvatar();
  }

  @override
  void didUpdateWidget(HomeBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _loadProfileAvatar();
    }
  }

  Future<void> _loadProfileAvatar() async {
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId != null) {
        // First try to load from storage for immediate display
        final accounts = await SecureStorage.getSavedAccounts();
        for (var acc in accounts) {
          if (acc['userId'] == profileId) {
            if (mounted) {
              setState(() {
                _avatarUrl = acc['avatarUrl'];
              });
            }
            break;
          }
        }
      }
      
      // Then update from API to get latest
      final apiClient = ApiClient().dio;
      final response = await apiClient.get(ApiConstants.getProfileMe);
      if (mounted && response.data['avatar_url'] != null) {
        setState(() {
          _avatarUrl = response.data['avatar_url'];
        });
      }
    } catch (e) {
      // Silently ignore errors and keep what's loaded
    }
  }

  String? get _fullAvatarUrl {
    if (_avatarUrl == null || _avatarUrl!.isEmpty) return null;
    if (_avatarUrl!.startsWith('http')) return _avatarUrl;
    return '${ApiConstants.mediaBaseUrl}/$_avatarUrl';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 85,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(child: _buildNavItem(0, 'Home', 'assets/images/home.png')),
          Expanded(child: _buildNavItem(1, 'Search', 'assets/images/search.png')),
          Expanded(child: _buildAddButton()),
          Expanded(child: _buildNavItem(3, 'Wallet', 'assets/images/wallet.png')),
          Expanded(child: _buildProfileItem(4)),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, String label, String assetPath) {
    final isSelected = widget.currentIndex == index;
    return GestureDetector(
      onTap: () => widget.onTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              assetPath,
              color: isSelected ? AppColors.primaryBlue : const Color(0xFF757575),
              width: 24,
              height: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.primaryBlue : const Color(0xFF757575),
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: () => widget.onTap(2),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: double.infinity,
        child: Center(
          child: Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFD9D9D9),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Image.asset('assets/images/add-circle.png', width: 24, height: 24, color: const Color(0xFF757575)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileItem(int index) {
    final isSelected = widget.currentIndex == index;
    return GestureDetector(
      onTap: () => widget.onTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: isSelected ? Border.all(color: AppColors.primaryBlue, width: 2) : null,
                    color: Colors.grey[200],
                  ),
                  child: ClipOval(
                    child: _fullAvatarUrl != null
                        ? CachedNetworkImage(
                            imageUrl: _fullAvatarUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Icon(Icons.person, color: Colors.grey, size: 16),
                            errorWidget: (context, url, error) => const Icon(Icons.person, color: Colors.grey, size: 16),
                          )
                        : const Icon(Icons.person, color: Colors.grey, size: 18),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Profile',
              style: TextStyle(
                color: isSelected ? AppColors.primaryBlue : const Color(0xFF757575),
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
