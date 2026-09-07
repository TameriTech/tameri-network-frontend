import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/buttons/custom_button.dart';
import '../../../auth/presentation/screens/signin_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const SignInScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              AppColors.lightBlueGradientStart,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Skip Button - Only visible on the first page
            if (_currentPage == 0)
              Positioned(
                top: 50,
                right: 20,
                child: TextButton(
                  onPressed: _navigateToLogin,
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      color: AppColors.accentOrange,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            // Page View Content
            PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
              children: [
                _buildPageContent(
                  image: 'assets/images/image_1.png',
                  title: 'Chaque sourire raconte une histoire.',
                  subtitle: 'À travers Tameri, connectez-vous avec les orphelinats du monde entier et faites partie de leur bonheur.',
                  isNetwork: false,
                ),
                _buildPageContent(
                  image: 'assets/images/image_2.png',
                  title: 'Une communauté, un avenir.',
                  subtitle: 'Aidez les orphelins à s\'épanouir en rejoignant notre réseau de soutien.',
                  isNetwork: false,
                ),
              ],
            ),

            // Bottom Navigation (Indicator & Button)
            Positioned(
              bottom: 40,
              left: 24,
              right: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Indicator
                  SmoothPageIndicator(
                    controller: _pageController,
                    count: 2,
                    effect: ExpandingDotsEffect(
                      spacing: 8,
                      dotWidth: 12,
                      dotHeight: 12,
                      dotColor: AppColors.accentOrange.withOpacity(0.2),
                      activeDotColor: AppColors.accentOrange,
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Continue Button
                  CustomButton(
                    text: 'Continue',
                    onPressed: () {
                      if (_currentPage < 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                        );
                      } else {
                        _navigateToLogin();
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageContent({
    required String image,
    required String title,
    required String subtitle,
    bool isNetwork = true,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Image with soft shadow/background effect like in the Figma
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  color: AppColors.accentOrange.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: isNetwork 
                  ? Image.network(
                      image,
                      height: 220,
                      fit: BoxFit.contain,
                    )
                  : Image.asset(
                      image,
                      height: 220,
                      fit: BoxFit.contain,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textBlack,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 100), // Space for bottom controls
        ],
      ),
    );
  }
}
