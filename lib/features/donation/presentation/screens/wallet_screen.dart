import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../home/presentation/widgets/home_bottom_nav_bar.dart';
import '../../../home/presentation/screens/home_screen.dart';
import 'payment_method_screen.dart';
import '../../../../core/services/donation_service.dart';
import '../../../../core/storage/secure_storage.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../../../../core/services/websocket_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final DonationService _donationService = DonationService();

  bool _isLoading = true;
  int _starBalance = 0;
  List<Map<String, dynamic>> _transactions = [];
  StreamSubscription? _walletSub;

  @override
  void initState() {
    super.initState();
    _loadWalletData();
    _walletSub = WebSocketService().walletStream.listen((event) {
      if (mounted) {
        if (event['type'] == 'wallet_updated') {
          _loadWalletData();
        }
      }
    });
  }

  @override
  void dispose() {
    _walletSub?.cancel();
    super.dispose();
  }

  Future<void> _loadWalletData() async {
    setState(() => _isLoading = true);
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId != null) {
        final walletData = await _donationService.getWalletBalance(profileId);
        final historyData = await _donationService.getTransactionHistory(profileId);

        if (walletData != null) {
          _starBalance = walletData['star_balance'] ?? 0;
        }
        if (historyData != null && historyData['transactions'] != null) {
          _transactions = List<Map<String, dynamic>>.from(historyData['transactions']);
        }
      }
    } catch (e) {
      print('Error loading wallet data: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'My Wallet',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _loadWalletData,
            color: AppColors.primaryBlue,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24.0),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBalanceCard(),
                const SizedBox(height: 32),
                const Text(
                  'Quick Actions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                _buildQuickActions(context),
                const SizedBox(height: 32),
                const Text(
                  'Recent Transactions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                _buildTransactionList(),
              ],
            ),
          ),
        ),
    );
  }

  Widget _buildBalanceCard() {
    final estimatedValue = _starBalance / 100.0;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, Color(0xFF0D47A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Available Stars',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.star, color: Color(0xFFFFD700), size: 32),
              const SizedBox(width: 12),
              Text(
                NumberFormat.decimalPattern().format(_starBalance),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Estimated Value: \$${estimatedValue.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        _buildActionItem(
          context,
          icon: Icons.add_circle_outline,
          label: 'Reload',
          color: AppColors.accentOrange,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PaymentMethodScreen()),
            ).then((_) => _loadWalletData());
          },
        ),
        _buildActionItem(
          context,
          icon: Icons.send_outlined,
          label: 'Send',
          color: AppColors.primaryBlue,
          onTap: () {},
        ),
        _buildActionItem(
          context,
          icon: Icons.account_balance_wallet_outlined,
          label: 'Withdraw',
          color: Colors.green,
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildActionItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[800],
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionList() {
    if (_transactions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text('No transactions yet', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _transactions.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final tx = _transactions[index];
        final type = tx['transaction_type'];
        final isPositive = type == 'star_purchase' || type == 'payout_refund' || type == 'gift_received';
        
        String title = 'Transaction';
        if (type == 'star_purchase') title = 'Account Reload';
        else if (type == 'gift_sent') title = 'Donation Sent';
        else if (type == 'fundraising_contribution') title = 'Fundraising Donation';
        else if (type == 'gift_received') title = 'Donation Received';
        else if (type == 'payout') title = 'Withdrawal';
        
        final notes = tx['notes'] ?? title;
        final amountStars = tx['amount_stars'];
        final amountCents = tx['amount_cents'];
        
        String amountText = '';
        if (amountStars != null) {
          amountText = '${amountStars > 0 ? '+' : ''}$amountStars Stars';
        } else if (amountCents != null) {
          amountText = '${amountCents > 0 ? '+' : ''}\$${(amountCents.abs() / 100).toStringAsFixed(2)}';
        }

        final date = DateTime.tryParse(tx['timestamp'] ?? '');
        final dateStr = date != null ? DateFormat('MMM d, y h:mm a').format(date.toLocal()) : '';

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isPositive ? Colors.green : Colors.red).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPositive ? Icons.add : Icons.remove,
              color: isPositive ? Colors.green : Colors.red,
              size: 20,
            ),
          ),
          title: Text(
            notes,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            dateStr,
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
          trailing: Text(
            amountText,
            style: TextStyle(
              color: isPositive ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        );
      },
    );
  }
}
