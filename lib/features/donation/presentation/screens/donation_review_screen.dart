import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_constants.dart';
import 'loading_screen.dart';

class DonationReviewScreen extends StatelessWidget {
  final String orphanageName;
  final String donationType;
  final int quantity;
  final int totalStars;
  final String? orphanageLocation;
  final String? orphanageImage;
  
  // New fields for backend
  final String? receiverProfileId;
  final String? giftId;
  final String? postId;

  const DonationReviewScreen({
    super.key,
    required this.orphanageName,
    required this.donationType,
    required this.quantity,
    required this.totalStars,
    this.orphanageLocation = 'Douala, Cameroun',
    this.orphanageImage = 'assets/images/logo.png',
    this.receiverProfileId,
    this.giftId,
    this.postId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Review Donation',
          style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildOrphanageHeader(),
            const SizedBox(height: 32),
            const Text(
              'Verify your donation details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildReviewCard(),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LoadingScreen(
                        isDonation: true,
                        orphanageName: orphanageName,
                        amount: '$totalStars Stars',
                        orphanageImage: orphanageImage,
                        orphanageLocation: orphanageLocation,
                        receiverProfileId: receiverProfileId,
                        giftId: giftId,
                        quantity: quantity,
                        postId: postId,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  elevation: 0,
                ),
                child: const Text(
                  'Confirm & Send',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildOrphanageHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildAvatar(),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      orphanageName,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          orphanageLocation ?? 'Location not set',
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSimpleStat('125k', 'Likes'),
              _buildSimpleStat('150', 'Children'),
              _buildSimpleStat('125', 'Visitors'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    if (orphanageImage != null && orphanageImage!.isNotEmpty) {
      final isNetwork = orphanageImage!.startsWith('http');
      final isRelativeNetwork = orphanageImage!.contains('/') && !orphanageImage!.startsWith('assets/');
      final fullUrl = isNetwork ? orphanageImage : (isRelativeNetwork ? '${ApiConstants.mediaBaseUrl}/$orphanageImage' : null);

      if (fullUrl != null) {
        return CircleAvatar(
          radius: 30,
          backgroundImage: CachedNetworkImageProvider(fullUrl),
        );
      } else {
        return CircleAvatar(
          radius: 30,
          backgroundImage: AssetImage(orphanageImage!),
        );
      }
    }
    return const CircleAvatar(
      radius: 30,
      backgroundImage: AssetImage('assets/images/logo.png'),
    );
  }

  Widget _buildSimpleStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildReviewCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildRow('Donation Type', donationType),
          const Divider(height: 32),
          _buildRow('Quantity', 'x$quantity'),
          const Divider(height: 32),
          _buildRow('Total Stars', '$totalStars Stars', isBold: true),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontSize: isBold ? 16 : 14,
            color: AppColors.textBlack,
          ),
        ),
      ],
    );
  }
}
