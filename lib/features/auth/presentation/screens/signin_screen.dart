import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/inputs/custom_text_field.dart';
import '../../../../shared/widgets/buttons/custom_button.dart';
import '../../../../shared/widgets/layout/tameri_logo.dart';
import '../../../../shared/widgets/loading/loading_overlay.dart';
import '../../../../core/utils/error_parser.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../home/presentation/screens/home_screen.dart';
import 'signup_screen.dart';
import 'forgot_password_screen.dart';
import '../../data/repositories/auth_api.dart';
import '../../../../core/services/websocket_service.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool _rememberMe = false;
  bool _isLoading = false;
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthApi _authApi = AuthApi();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSignIn() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      _showError('Please fill in your email/phone and password to continue.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await _authApi.login(identifier, password);

      await SecureStorage.saveToken(response.accessToken);
      await SecureStorage.saveRefreshToken(response.refreshToken);
      await SecureStorage.saveProfileId(response.userId);
      await SecureStorage.setRememberMe(_rememberMe);
      await SecureStorage.saveAccount(identifier, response.accessToken, response.refreshToken, response.userId);

      if (mounted) {
        WebSocketService().connect();
        setState(() => _isLoading = false);
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError(parseError(e));
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 5),
      ),
    );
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
                const SizedBox(height: 8),
                Center(child: TameriLogo(size: 72)),
                const SizedBox(height: 20),
                Text(
                  'Welcome back',
                  style: GoogleFonts.inter(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textBlack,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in to access your Tameri space',
                  style: GoogleFonts.inter(fontSize: 14, color: AppColors.textLightGrey),
                ),
                const SizedBox(height: 32),
                CustomTextField(
                  label: 'Email or phone number',
                  hint: 'Enter email or phone number',
                  keyboardType: TextInputType.emailAddress,
                  controller: _identifierController,
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'Password',
                  hint: 'Enter your password',
                  isPassword: true,
                  controller: _passwordController,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (val) => setState(() => _rememberMe = val ?? false),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      activeColor: AppColors.primaryBlue,
                    ),
                    const Text('Remember me', style: TextStyle(color: AppColors.textGrey)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
                        );
                      },
                      child: const Text(
                        'Forgot your password?',
                        style: TextStyle(color: AppColors.textGrey, decoration: TextDecoration.underline),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                CustomButton(text: 'Sign In', onPressed: _handleSignIn),
                const SizedBox(height: 16),
                CustomButton(
                  text: 'Create an account',
                  isSecondary: true,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SignUpScreen()),
                    );
                  },
                ),
                const SizedBox(height: 32),
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('Or', style: TextStyle(color: AppColors.textLightGrey)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 32),
                CustomButton(
                  text: 'Sign in with Google',
                  isSecondary: true,
                  icon: Image.asset('assets/images/google-logo.png', height: 24),
                  onPressed: () {},
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
          if (_isLoading)
            TameriLoadingOverlay(
              message: LoadingConfig.signingIn.message,
              icon: LoadingConfig.signingIn.icon,
            ),
        ],
      ),
    );
  }
}
