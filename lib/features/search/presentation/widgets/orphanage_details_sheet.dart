import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_constants.dart';
import '../screens/orphanage_needs_screen.dart';

enum OrphanageSheetState { collapsed, minimized, expanded }

class OrphanageDetailsSheet extends StatelessWidget {
  final OrphanageSheetState state;
  final VoidCallback onToggle;
  final VoidCallback onAdd;
  final VoidCallback? onViewProfile;
  final VoidCallback? onDonate;
  final String orphanageName;
  final String distanceText;

  // Real data fields
  final String? avatarUrl;
  final String? bio;
  final String? motto;
  final String? city;
  final String? streetAddress;
  final String? country;
  final String? establishmentDate;
  final int? numberOfChildren;
  final int? followersCount;
  final int? donationsReceivedCount;
  final String? verificationStatus;
  final String? profileId;

  const OrphanageDetailsSheet({
    super.key,
    required this.state,
    required this.onToggle,
    required this.onAdd,
    this.onViewProfile,
    this.onDonate,
    this.orphanageName = 'Orphanage',
    this.distanceText = '0.0 km',
    this.avatarUrl,
    this.bio,
    this.motto,
    this.city,
    this.country,
    this.streetAddress,
    this.establishmentDate,
    this.numberOfChildren,
    this.followersCount,
    this.donationsReceivedCount,
    this.verificationStatus,
    this.profileId,
  });

  String? get _resolvedAvatarUrl {
    if (avatarUrl == null || avatarUrl!.isEmpty) return null;
    if (avatarUrl!.startsWith('http')) return avatarUrl;
    return '${ApiConstants.mediaBaseUrl}/$avatarUrl';
  }

  bool get _isVerified =>
      verificationStatus == 'approved' || verificationStatus == 'verified';

  String get _locationText {
    final parts = <String>[];
    if (streetAddress != null && streetAddress!.isNotEmpty) parts.add(streetAddress!);
    if (city != null && city!.isNotEmpty) parts.add(city!);
    if (country != null && country!.isNotEmpty) parts.add(country!);
    return parts.isNotEmpty ? parts.join(', ') : 'Location not set';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Container(
            width: 60,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFE8ECF4),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(height: 16),

          if (state == OrphanageSheetState.collapsed)
            _buildCollapsedView()
          else
            _buildExpandedOrMinimizedView(context),
        ],
      ),
    );
  }

  Widget _buildAvatar({double radius = 30}) {
    final url = _resolvedAvatarUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFF7F8F9),
      backgroundImage: url != null ? CachedNetworkImageProvider(url) : null,
      child: url == null
          ? Icon(Icons.home_work_rounded, size: radius * 0.8, color: AppColors.primaryBlue)
          : null,
    );
  }

  Widget _buildCollapsedView() {
    return Row(
      children: [
        _buildAvatar(radius: 30),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      orphanageName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_isVerified) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.check_circle, color: AppColors.primaryBlue, size: 16),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: Color(0xFFBDBDBD), size: 14),
                  const SizedBox(width: 4),
                  Text(distanceText, style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 13)),
                  if (establishmentDate != null && establishmentDate!.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    const Icon(Icons.cake_outlined, color: Color(0xFFBDBDBD), size: 14),
                    const SizedBox(width: 4),
                    Text(establishmentDate!, style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 13)),
                  ],
                ],
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onAdd,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.add, color: Color(0xFF757575), size: 24),
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedOrMinimizedView(BuildContext context) {
    return Column(
      children: [
        Align(
          alignment: Alignment.topRight,
          child: GestureDetector(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                state == OrphanageSheetState.minimized ? Icons.remove : Icons.close,
                color: const Color(0xFF757575),
                size: 20,
              ),
            ),
          ),
        ),
        _buildAvatar(radius: 40),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                orphanageName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_isVerified) ...[
              const SizedBox(width: 6),
              const Icon(Icons.check_circle, color: AppColors.primaryBlue, size: 18),
            ],
          ],
        ),
        if (motto != null && motto!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              motto!,
              style: const TextStyle(color: Color(0xFF757575), fontSize: 14),
              textAlign: TextAlign.center,
            ),
          )
        else if (bio != null && bio!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              bio!,
              style: const TextStyle(color: Color(0xFF757575), fontSize: 14),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (establishmentDate != null && establishmentDate!.isNotEmpty) ...[
              const Icon(Icons.cake_outlined, color: Color(0xFFBDBDBD), size: 16),
              const SizedBox(width: 4),
              Text(establishmentDate!, style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 12)),
              const SizedBox(width: 16),
            ],
            const Icon(Icons.location_on, color: Color(0xFFBDBDBD), size: 16),
            const SizedBox(width: 4),
            Text(_locationText, style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 12)),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStat('${donationsReceivedCount ?? 0}', 'Donations'),
            _buildStat('${numberOfChildren ?? 0}', 'Children'),
            _buildStat('${followersCount ?? 0}', 'Followers'),
          ],
        ),
        const SizedBox(height: 32),
        if (state == OrphanageSheetState.minimized)
          _buildMinimizedActions()
        else
          _buildExpandedNeeds(context),
      ],
    );
  }

  Widget _buildMinimizedActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onDonate,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Donations', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: onViewProfile,
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: AppColors.primaryBlue),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.visibility_outlined, color: AppColors.primaryBlue, size: 20),
                const SizedBox(width: 8),
                Text('View profile', style: TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedNeeds(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Orphanage needs',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 16),
        _buildNeedRow('Clothing & Shoes'),
        _buildNeedRow('Food & Nutrition'),
        _buildNeedRow('School Supplies'),
        const SizedBox(height: 20),
        Center(
          child: TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => OrphanageNeedsScreen(profileId: profileId)),
              );
            },
            child: const Text(
              'See all',
              style: TextStyle(color: AppColors.accentOrange, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        Text(label, style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 14)),
      ],
    );
  }

  Widget _buildNeedRow(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Image.asset('assets/images/wallet.png', width: 24, height: 24, color: const Color(0xFF757575)),
          const SizedBox(width: 16),
          Text(title, style: const TextStyle(fontSize: 16)),
          const Spacer(),
          Image.asset('assets/images/add-circle.png', width: 24, height: 24, color: AppColors.accentOrange.withOpacity(0.5)),
        ],
      ),
    );
  }
}
