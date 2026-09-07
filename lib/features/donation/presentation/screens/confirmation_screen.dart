import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../home/presentation/widgets/home_bottom_nav_bar.dart';
import '../../../home/presentation/screens/home_screen.dart';

class ConfirmationScreen extends StatelessWidget {
  final String title;
  final String message;
  final String? amount;
  final String? recipient;
  final String? transactionType;
  final String? imagePath;
  final String? extraInfo;

  const ConfirmationScreen({
    super.key,
    this.title = 'Confirmation',
    this.message = 'Your transaction has been processed successfully.',
    this.amount,
    this.recipient,
    this.transactionType,
    this.imagePath,
    this.extraInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8F9),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.grey, size: 20),
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),
        title: Text(
          transactionType ?? 'Confirmation',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          children: [
            const SizedBox(height: 40),
            _buildStatusIcon(),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 40),
            _buildDetailsCard(),
            const SizedBox(height: 40),
            GestureDetector(
              onTap: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text(
                'Back to home',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentOrange,
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: HomeBottomNavBar(
        currentIndex: 3,
        onTap: (index) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => HomeScreen(initialIndex: index)),
            (route) => false,
          );
        },
      ),
    );
  }

  Widget _buildStatusIcon() {
    return Container(
      width: 80,
      height: 80,
      decoration: const BoxDecoration(
        color: Color(0xFFA5E1BF),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.check,
        color: Colors.green,
        size: 40,
      ),
    );
  }

  Widget _buildDetailsCard() {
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
          if (imagePath != null) ...[
            Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey[100]!, width: 2),
                ),
                clipBehavior: Clip.hardEdge,
                child: Image.asset(
                  imagePath!,
                  fit: recipient != null ? BoxFit.cover : BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    // Fallback to icon if the image doesn't exist
                    return const Icon(Icons.account_balance_wallet, size: 40, color: Colors.grey);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (recipient != null) ...[
            Center(
              child: Text(
                recipient!,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 4),
          ],
          if (extraInfo != null) ...[
            Center(child: Text(extraInfo!, style: const TextStyle(color: Colors.grey, fontSize: 13))),
            const SizedBox(height: 16),
          ],
          if (recipient != null && transactionType != 'Reload') ...[
            const Divider(height: 16),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSimpleStat('125k', 'Likes'),
                _buildSimpleStat('150', 'Children'),
                _buildSimpleStat('125', 'Visitors'),
              ],
            ),
          ],
          const Divider(height: 32),
          if (amount != null) _buildDetailRow('Amount', amount!),
          if (transactionType != null) ...[
            const Divider(height: 24),
            _buildDetailRow('Method', transactionType!),
          ],
        ],
      ),
    );
  }

  Widget _buildSimpleStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textBlack)),
      ],
    );
  }
}
