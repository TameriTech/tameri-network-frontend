import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/inputs/custom_text_field.dart';
import '../../../../shared/widgets/buttons/custom_button.dart';
import '../../../../shared/widgets/layout/tameri_logo.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import '../../../../shared/widgets/loading/loading_overlay.dart';
import '../../../../core/utils/error_parser.dart';
import '../../data/repositories/auth_api.dart';
import '../../data/models/auth_models.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../profile/presentation/screens/orphanage_setup_screen.dart';
import '../../../../core/services/websocket_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  // 0 = Orphanage, 1 = Visitor
  int _selectedTabIndex = 0;
  bool _acceptTerms = false;
  bool _isLoading = false;

  // --- Visitor-only controllers ---
  final TextEditingController _visitorFirstNameController = TextEditingController();
  final TextEditingController _visitorLastNameController = TextEditingController();
  final TextEditingController _visitorEmailController = TextEditingController();

  // --- Orphanage-only controllers ---
  final TextEditingController _orphanageNameController = TextEditingController();
  final TextEditingController _registrationNumberController = TextEditingController();
  final TextEditingController _repFirstNameController = TextEditingController();
  final TextEditingController _orphanageEmailController = TextEditingController();

  // --- Shared controllers ---
  String _completePhoneNumber = '';
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  final AuthApi _authApi = AuthApi();

  @override
  void dispose() {
    _visitorFirstNameController.dispose();
    _visitorLastNameController.dispose();
    _visitorEmailController.dispose();
    _orphanageNameController.dispose();
    _registrationNumberController.dispose();
    _repFirstNameController.dispose();
    _orphanageEmailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Clears ALL form fields when switching tabs so no data bleeds over
  void _clearAllFields() {
    _visitorFirstNameController.clear();
    _visitorLastNameController.clear();
    _visitorEmailController.clear();
    _orphanageNameController.clear();
    _registrationNumberController.clear();
    _repFirstNameController.clear();
    _orphanageEmailController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    _completePhoneNumber = '';
    setState(() => _acceptTerms = false);
  }

  void _handleRegister() async {
    final isOrphanage = _selectedTabIndex == 0;

    // --- Validation ---
    if (!_acceptTerms) {
      _showError('Please accept the terms and conditions to continue.');
      return;
    }

    if (isOrphanage) {
      if (_orphanageNameController.text.trim().isEmpty) {
        _showError('Orphanage name is required.');
        return;
      }
      if (_repFirstNameController.text.trim().isEmpty) {
        _showError('Representative name is required.');
        return;
      }
      if (_orphanageEmailController.text.trim().isEmpty) {
        _showError('Orphanage email is required.');
        return;
      }
    } else {
      if (_visitorFirstNameController.text.trim().isEmpty || _visitorLastNameController.text.trim().isEmpty) {
        _showError('First and last name are required.');
        return;
      }
      if (_visitorEmailController.text.trim().isEmpty) {
        _showError('Email address is required.');
        return;
      }
    }

    if (_completePhoneNumber.isEmpty) {
      _showError('Phone number is required.');
      return;
    }

    if (_passwordController.text.length < 8) {
      _showError('Password must be at least 8 characters long.');
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showError('Passwords do not match. Please try again.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final registerData = UserRegister(
        firstName: isOrphanage ? _repFirstNameController.text.trim() : _visitorFirstNameController.text.trim(),
        lastName: isOrphanage ? '' : _visitorLastNameController.text.trim(),
        email: isOrphanage ? _orphanageEmailController.text.trim() : _visitorEmailController.text.trim(),
        password: _passwordController.text,
        profileType: isOrphanage ? 'orphanage' : 'visitor',
        phoneNumber: _completePhoneNumber,
        orphanageName: isOrphanage ? _orphanageNameController.text.trim() : null,
        registrationNumber: isOrphanage ? _registrationNumberController.text.trim() : '',
      );

      final response = await _authApi.register(registerData);

      await SecureStorage.saveToken(response.accessToken);
      await SecureStorage.saveRefreshToken(response.refreshToken);
      await SecureStorage.saveProfileId(response.userId);

      if (mounted) {
        WebSocketService().connect();
        setState(() => _isLoading = false);

        if (isOrphanage) {
          // Orphanages go to profile setup wizard
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const OrphanageSetupScreen()),
            (route) => false,
          );
        } else {
          // Visitors go straight to their profile
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Welcome to Tameri! Your account is ready.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen(initialIndex: 4)),
            (route) => false,
          );
        }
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOrphanage = _selectedTabIndex == 0;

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
                const SizedBox(height: 6),
                const Center(child: TameriLogo(size: 72)),
                const SizedBox(height: 20),
                _buildToggleTabs(),
                const SizedBox(height: 20),
                Text(
                  isOrphanage ? 'Register Orphanage' : 'Create an Account',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textBlack,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isOrphanage
                      ? 'Register your orphanage to start receiving donations and support.'
                      : 'Join our community to discover and support orphanages worldwide.',
                  style: GoogleFonts.inter(fontSize: 13, color: AppColors.textLightGrey),
                ),
                const SizedBox(height: 32),

                // ── ORPHANAGE FORM ──────────────────────────────────────────
                if (isOrphanage) ...[
                  _buildSectionLabel('Orphanage Information', Icons.home_work_rounded),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Orphanage name',
                    hint: 'Enter the official name of the orphanage',
                    controller: _orphanageNameController,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Registration / NGO number',
                    hint: 'e.g. NGO-2024-CM-00123',
                    controller: _registrationNumberController,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Orphanage email',
                    hint: 'Official orphanage contact email',
                    keyboardType: TextInputType.emailAddress,
                    controller: _orphanageEmailController,
                  ),
                  const SizedBox(height: 28),
                  _buildSectionLabel('Representative Details', Icons.person_rounded),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Full name of director / Founder',
                    hint: 'Full name of director / Founder',
                    controller: _repFirstNameController,
                    maxLength: 30,
                  ),
                ]

                // ── VISITOR FORM ────────────────────────────────────────────
                else ...[
                  CustomTextField(
                    label: 'First name',
                    hint: 'Enter your first name',
                    controller: _visitorFirstNameController,
                    maxLength: 30,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Last name',
                    hint: 'Enter your last name',
                    controller: _visitorLastNameController,
                    maxLength: 30,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Email',
                    hint: 'Enter your email address',
                    keyboardType: TextInputType.emailAddress,
                    controller: _visitorEmailController,
                  ),
                ],

                // ── SHARED FIELDS ───────────────────────────────────────────
                const SizedBox(height: 20),
                const Text(
                  'Phone number',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textBlack),
                ),
                const SizedBox(height: 8),
                IntlPhoneField(
                  decoration: InputDecoration(
                    hintText: 'Enter phone number',
                    hintStyle: const TextStyle(color: AppColors.textLightGrey),
                    filled: true,
                    fillColor: const Color(0xFFF7F8F9),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  initialCountryCode: 'CM',
                  onChanged: (phone) {
                    _completePhoneNumber = phone.completeNumber;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Password',
                  hint: 'At least 8 characters',
                  isPassword: true,
                  controller: _passwordController,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Confirm password',
                  hint: 'Re-enter your password',
                  isPassword: true,
                  controller: _confirmPasswordController,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Checkbox(
                      value: _acceptTerms,
                      onChanged: (val) => setState(() => _acceptTerms = val ?? false),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      activeColor: AppColors.primaryBlue,
                    ),
                    const Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: 'I accept the ',
                          style: TextStyle(color: AppColors.textGrey, fontSize: 13),
                          children: [
                            TextSpan(
                              text: 'privacy policy',
                              style: TextStyle(color: AppColors.accentOrange, fontWeight: FontWeight.bold),
                            ),
                            TextSpan(text: ' and '),
                            TextSpan(
                              text: 'general terms of use',
                              style: TextStyle(color: AppColors.accentOrange, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                CustomButton(
                  text: isOrphanage ? 'Register Orphanage' : 'Create Account',
                  onPressed: _handleRegister,
                ),
                const SizedBox(height: 16),
                CustomButton(
                  text: 'Sign In',
                  isSecondary: true,
                  onPressed: () => Navigator.pop(context),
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
                const SizedBox(height: 48),
              ],
            ),
          ),
          if (_isLoading)
            TameriLoadingOverlay(
              message: _selectedTabIndex == 0 ? 'Registering your orphanage...' : 'Creating your account...',
              icon: Icons.person_add_rounded,
            ),
        ],
      ),
    );
  }

  Widget _buildToggleTabs() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8F9),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          Expanded(child: _buildTab(label: 'Orphanage', index: 0)),
          Expanded(child: _buildTab(label: 'Visitor', index: 1)),
        ],
      ),
    );
  }

  Widget _buildTab({required String label, required int index}) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () {
        if (_selectedTabIndex != index) {
          _clearAllFields();
          setState(() => _selectedTabIndex = index);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentOrange : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textLightGrey,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: AppColors.primaryBlue),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textBlack,
          ),
        ),
      ],
    );
  }
}
