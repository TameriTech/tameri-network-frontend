import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/star_pricing.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../../../home/presentation/widgets/home_bottom_nav_bar.dart';
import 'orange_money_screen.dart';
import 'stripe_screen.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';

class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({super.key});

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  final TextEditingController _starsCtrl = TextEditingController(text: '500');
  String? _country;
  final List<int> _quickPicks = const [100, 500, 1000, 5000];

  @override
  void initState() {
    super.initState();
    _starsCtrl.addListener(() => setState(() {}));
    _loadCountry();
  }

  Future<void> _loadCountry() async {
    try {
      final res = await ApiClient().dio.get(ApiConstants.getProfileMe);
      if (mounted) setState(() => _country = res.data['country']?.toString());
    } catch (_) {/* display falls back to USD */}
  }

  @override
  void dispose() {
    _starsCtrl.dispose();
    super.dispose();
  }

  int get _stars => int.tryParse(_starsCtrl.text.trim()) ?? 0;
  double get _amountUsd => StarPricing.usdForStars(_stars);
  bool get _valid => _stars >= StarPricing.minStars && _stars <= StarPricing.maxStars;

  void _goToPayment(Widget screen) {
    if (!_valid) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Enter between ${StarPricing.minStars} and ${StarPricing.maxStars} stars.',
        ),
      ));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8F9),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.grey, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Buy stars',
            style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
        actions: const [UniversalAppBarActions()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('How many stars do you want to buy?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.black)),
            const SizedBox(height: 8),
            Text('100 stars = \$1. You will be charged in USD; the amount below is an estimate in your local currency.',
                style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.4)),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Icon(Icons.star, color: Color(0xFFFFD700)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _starsCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: 'Number of stars',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: _quickPicks.map((n) {
                final selected = _stars == n;
                return ChoiceChip(
                  label: Text('$n'),
                  selected: selected,
                  onSelected: (_) => _starsCtrl.text = '$n',
                  selectedColor: AppColors.primaryBlue.withOpacity(0.15),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            _summaryCard(),
            const SizedBox(height: 28),
            const Text('Choose your payment method',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _methodCard(
                    title: 'Orange Money',
                    iconBgColor: Colors.black,
                    iconWidget: const Icon(Icons.swap_horiz, color: AppColors.accentOrange, size: 30),
                    onTap: () => _goToPayment(OrangeMoneyScreen(
                      amountUsd: _amountUsd,
                      stars: _stars,
                      paymentLogo: 'assets/images/orange_money.png',
                    )),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _methodCard(
                    title: 'Mobile Money',
                    iconBgColor: const Color(0xFFFFCC00),
                    iconWidget: const Text('MTN\nMoMo',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.blue)),
                    onTap: () => _goToPayment(OrangeMoneyScreen(
                      amountUsd: _amountUsd,
                      stars: _stars,
                      paymentLogo: 'assets/images/orange_money.png',
                    )),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _methodCard(
                    title: 'Stripe',
                    iconBgColor: const Color(0xFF635BFF),
                    iconWidget: const Text('S',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                    onTap: () => _goToPayment(StripeScreen(amountUsd: _amountUsd, stars: _stars)),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(child: SizedBox()),
              ],
            ),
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

  Widget _summaryCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Order summary',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 14),
          _summaryRow('Stars', '$_stars'),
          const SizedBox(height: 10),
          _summaryRow('Estimated (${_country ?? 'local'})', StarPricing.localOnly(_stars, _country)),
          const SizedBox(height: 10),
          const Divider(color: Color(0xFFEEEEEE)),
          const SizedBox(height: 10),
          _summaryRow('Total (USD)', '\$${_amountUsd.toStringAsFixed(2)}', bold: true),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 16 : 14,
      color: Colors.black87,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label, style: style), Text(value, style: style)],
    );
  }

  Widget _methodCard({
    required String title,
    required Color iconBgColor,
    required Widget iconWidget,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: iconBgColor, shape: BoxShape.circle),
              child: Center(child: iconWidget),
            ),
            const SizedBox(height: 12),
            Text(title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black)),
          ],
        ),
      ),
    );
  }
}
