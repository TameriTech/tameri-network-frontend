import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../screens/donations_screen.dart';
import '../screens/donation_review_screen.dart';
import '../../../../core/services/donation_service.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/network/api_constants.dart';

class DonationTypeBottomSheet extends StatefulWidget {
  final String orphanageName;
  final String orphanageImage;
  final String receiverProfileId;
  final String? postId;

  const DonationTypeBottomSheet({
    super.key,
    required this.orphanageName,
    required this.orphanageImage,
    required this.receiverProfileId,
    this.postId,
  });

  @override
  State<DonationTypeBottomSheet> createState() => _DonationTypeBottomSheetState();
}

class _DonationTypeBottomSheetState extends State<DonationTypeBottomSheet> {
  final DonationService _donationService = DonationService();

  List<Map<String, dynamic>> _catalog = [];
  Map<String, dynamic>? _selectedGift;
  int _quantity = 1;
  int _starsBalance = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final catalog = await _donationService.getGiftCatalog();
      final profileId = await SecureStorage.getProfileId();
      
      if (profileId != null) {
        final walletData = await _donationService.getWalletBalance(profileId);
        if (walletData != null) {
          _starsBalance = walletData['star_balance'] ?? 0;
        }
      }

      setState(() {
        _catalog = catalog;
        if (_catalog.isNotEmpty) {
          _selectedGift = _catalog.first;
        }
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading donation data: $e');
      setState(() => _isLoading = false);
    }
  }

  int get _totalAmount => _quantity * ((_selectedGift?['star_cost'] as num?)?.toInt() ?? 0);
  bool get _hasEnoughBalance => _starsBalance >= _totalAmount;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        height: 300,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildAvatar(),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Donating to',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF757575),
                      ),
                    ),
                    Text(
                      widget.orphanageName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBlack,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Select the type of need',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.textBlack,
            ),
          ),
          const SizedBox(height: 20),
          if (_catalog.isEmpty)
            const Text("No items available in the catalog.")
          else
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                itemCount: _catalog.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final gift = _catalog[index];
                  final isSelected = _selectedGift?['id'] == gift['id'];
                  final price = gift['star_cost'] ?? 0;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedGift = gift;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primaryBlue.withOpacity(0.05) : Colors.white,
                        border: Border.all(
                          color: isSelected ? AppColors.primaryBlue : Colors.grey.shade200,
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: isSelected ? [
                          BoxShadow(
                            color: AppColors.primaryBlue.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ] : [],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.primaryBlue : Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.volunteer_activism_rounded,
                              color: isSelected ? Colors.white : Colors.grey.shade600,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  gift['name'] ?? 'Gift',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: AppColors.textBlack,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$price Black stars',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.primaryBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle, color: AppColors.primaryBlue, size: 28)
                          else
                            Icon(Icons.circle_outlined, color: Colors.grey.shade300, size: 28),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 24),
          const Divider(color: Color(0xFFEEEEEE)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Quantity',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textBlack,
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (_quantity > 1) setState(() => _quantity--);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE0B2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.remove, size: 16, color: AppColors.accentOrange),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '$_quantity',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.accentOrange,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() => _quantity++);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE0B2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.add, size: 16, color: AppColors.accentOrange),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0xFFEEEEEE)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBlack,
                ),
              ),
              Text(
                '$_totalAmount Stars',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Balance: $_starsBalance Stars',
                style: TextStyle(
                  fontSize: 12,
                  color: _hasEnoughBalance ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          if (!_hasEnoughBalance) ...[
            const SizedBox(height: 8),
            const Text(
              'Insufficient stars. Please reload your account.',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                if (_hasEnoughBalance && _selectedGift != null) {
                  // Review donation
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => DonationReviewScreen(
                        orphanageName: widget.orphanageName,
                        donationType: _selectedGift!['name'],
                        quantity: _quantity,
                        totalStars: _totalAmount,
                        receiverProfileId: widget.receiverProfileId,
                        giftId: _selectedGift!['id'],
                        orphanageImage: widget.orphanageImage,
                        postId: widget.postId,
                      ),
                    ),
                  );
                } else {
                  // Reload account
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const DonationsScreen()),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _hasEnoughBalance ? AppColors.primaryBlue : AppColors.accentOrange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                elevation: 0,
              ),
              child: Text(
                _hasEnoughBalance ? 'Donate Now' : 'Reload & Continue',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    if (widget.orphanageImage.isNotEmpty) {
      final isNetwork = widget.orphanageImage.startsWith('http');
      final isRelativeNetwork = widget.orphanageImage.contains('/') && !widget.orphanageImage.startsWith('assets/');
      final fullUrl = isNetwork ? widget.orphanageImage : (isRelativeNetwork ? '${ApiConstants.mediaBaseUrl}/${widget.orphanageImage}' : null);

      if (fullUrl != null) {
        return CircleAvatar(
          radius: 24,
          backgroundColor: Colors.grey[200],
          backgroundImage: CachedNetworkImageProvider(fullUrl),
        );
      } else {
        return CircleAvatar(
          radius: 24,
          backgroundColor: Colors.grey[200],
          backgroundImage: AssetImage(widget.orphanageImage),
        );
      }
    }
    return CircleAvatar(
      radius: 24,
      backgroundColor: Colors.grey[200],
      backgroundImage: const AssetImage('assets/images/logo.png'),
    );
  }
}
