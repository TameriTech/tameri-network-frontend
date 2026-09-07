import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'confirmation_screen.dart';
import '../../../../core/services/donation_service.dart';
import '../../../../core/storage/secure_storage.dart';

class LoadingScreen extends StatefulWidget {
  final bool isDonation;
  final String? orphanageName;
  final String? amount;
  final String? transactionType;
  final String? orphanageImage;
  final String? orphanageLocation;
  final String? paymentLogo;
  
  // Backend properties
  final String? receiverProfileId;
  final String? giftId;
  final int? quantity;
  final String? postId;
  final double? amountUsd;
  final String? paymentToken;

  const LoadingScreen({
    super.key,
    this.isDonation = false,
    this.orphanageName,
    this.amount,
    this.transactionType,
    this.orphanageImage,
    this.orphanageLocation,
    this.paymentLogo,
    this.receiverProfileId,
    this.giftId,
    this.quantity,
    this.postId,
    this.amountUsd,
    this.paymentToken,
  });

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  final DonationService _donationService = DonationService();

  @override
  void initState() {
    super.initState();
    _processTransaction();
  }

  Future<void> _processTransaction() async {
    bool success = false;
    
    try {
      final senderProfileId = await SecureStorage.getProfileId();
      
      if (widget.isDonation) {
        if (senderProfileId != null && widget.receiverProfileId != null && widget.giftId != null && widget.quantity != null) {
          success = await _donationService.sendGift(
            senderProfileId: senderProfileId,
            receiverProfileId: widget.receiverProfileId!,
            giftId: widget.giftId!,
            quantity: widget.quantity!,
            postId: widget.postId,
          );
        }
      } else {
        if (senderProfileId != null && widget.amountUsd != null && widget.paymentToken != null) {
          success = await _donationService.buyStars(
            senderProfileId,
            widget.amountUsd!,
            widget.paymentToken!,
          );
        }
      }
    } catch (e) {
      print('Transaction failed: $e');
    }

    if (!mounted) return;

    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ConfirmationScreen(
            title: widget.isDonation ? 'Donation Successful' : 'Reload Successful',
            message: widget.isDonation 
              ? 'Thank you for your generosity! Your donation has been sent.'
              : 'Your account has been successfully topped up.',
            recipient: widget.isDonation ? widget.orphanageName : null,
            amount: widget.amount,
            transactionType: widget.transactionType,
            imagePath: widget.isDonation ? widget.orphanageImage : widget.paymentLogo,
            extraInfo: widget.isDonation ? widget.orphanageLocation : null,
          ),
        ),
      );
    } else {
      // Show error dialog and pop
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Transaction Failed'),
          content: Text(widget.isDonation 
            ? 'Failed to send donation. Please try again later.'
            : 'Failed to process payment. Please check your payment details.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                Navigator.of(context).pop(); // Close LoadingScreen
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 50,
              height: 50,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                strokeWidth: 4,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              widget.isDonation ? 'Processing Donation...' : 'Processing Payment...',
              style: const TextStyle(
                color: AppColors.primaryBlue,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Please do not close the app',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
