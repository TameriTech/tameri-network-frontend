import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/inputs/custom_text_field.dart';
import '../../../../shared/widgets/buttons/custom_button.dart';
import '../../../../shared/widgets/layout/tameri_logo.dart';
import '../../../../shared/widgets/loading/loading_overlay.dart';
import '../../../../core/utils/error_parser.dart';
import '../../data/repositories/auth_api.dart';
import 'signin_screen.dart';

class NewPasswordScreen extends StatefulWidget {
  final String identifier;
  final String code;

  const NewPasswordScreen({
    super.key,
    required this.identifier,
    required this.code,
  });

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final AuthApi _authApi = AuthApi();
  bool _isLoading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleConfirm() async {
    if (_passwordController.text.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 8 characters')),
      );
      return;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authApi.resetPasswordWithOtp(
        widget.identifier,
        widget.code,
        _passwordController.text,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset successfully! Please sign in.'),
            backgroundColor: Colors.green,
          ),
        );
        // Clear entire navigation stack back to sign in
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const SignInScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(parseError(e))),
            ]),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Center(child: const TameriLogo(size: 80)),
                const SizedBox(height: 40),
                const Text(
                  'New password',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBlack,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Create a strong password for your account. It must be at least 8 characters.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textLightGrey,
                  ),
                ),
                const SizedBox(height: 32),
                CustomTextField(
                  label: 'New password',
                  hint: 'Enter new password',
                  isPassword: true,
                  controller: _passwordController,
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'Confirm password',
                  hint: 'Confirm new password',
                  isPassword: true,
                  controller: _confirmPasswordController,
                ),
                const SizedBox(height: 40),
                CustomButton(text: 'Confirm', onPressed: _handleConfirm),
              ],
            ),
          ),
          if (_isLoading)
            const TameriLoadingOverlay(
              message: 'Resetting password...',
              icon: Icons.lock_reset_rounded,
            ),
        ],
      ),
    );
  }
}
