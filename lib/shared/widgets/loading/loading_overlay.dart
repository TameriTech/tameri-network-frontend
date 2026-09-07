import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Contextual full-screen overlay loading indicator.
/// Shows an animated icon and message describing the current operation.
class TameriLoadingOverlay extends StatefulWidget {
  final String message;
  final IconData icon;

  const TameriLoadingOverlay({
    super.key,
    required this.message,
    this.icon = Icons.hourglass_empty_rounded,
  });

  @override
  State<TameriLoadingOverlay> createState() => _TameriLoadingOverlayState();
}

class _TameriLoadingOverlayState extends State<TameriLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.6),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 48),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlue.withOpacity(0.15),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (_, child) => Transform.scale(
                  scale: _scaleAnimation.value,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: child,
                  ),
                ),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    color: AppColors.primaryBlue,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textBlack,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Predefined loading configs for common operations ──────────────────────────

class LoadingConfig {
  static const signingIn = _LoadingProps(
    message: 'Signing you in...',
    icon: Icons.login_rounded,
  );
  static const creatingAccount = _LoadingProps(
    message: 'Creating your account...',
    icon: Icons.person_add_rounded,
  );
  static const sendingCode = _LoadingProps(
    message: 'Sending verification code...',
    icon: Icons.mark_email_unread_rounded,
  );
  static const verifyingCode = _LoadingProps(
    message: 'Verifying your code...',
    icon: Icons.verified_rounded,
  );
  static const resettingPassword = _LoadingProps(
    message: 'Resetting your password...',
    icon: Icons.lock_reset_rounded,
  );
  static const loadingProfile = _LoadingProps(
    message: 'Loading your profile...',
    icon: Icons.account_circle_rounded,
  );
  static const updatingProfile = _LoadingProps(
    message: 'Saving your changes...',
    icon: Icons.save_rounded,
  );
  static const uploadingImage = _LoadingProps(
    message: 'Uploading your image...',
    icon: Icons.cloud_upload_rounded,
  );
  static const loadingSettings = _LoadingProps(
    message: 'Loading settings...',
    icon: Icons.settings_rounded,
  );
  static const savingSettings = _LoadingProps(
    message: 'Saving your settings...',
    icon: Icons.check_circle_rounded,
  );
}

class _LoadingProps {
  final String message;
  final IconData icon;
  const _LoadingProps({required this.message, required this.icon});
}
