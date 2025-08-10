import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'dart:async';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  Timer? _autoScrollTimer;
  int _currentPage = 0;
  bool _userInteracted = false;

  final List<OnboardingSlide> _slides = [
    OnboardingSlide(
      title: 'Smart Resume Builder',
      subtitle: 'AI-Powered Professional Resumes',
      description:
          'Create stunning, professional resumes tailored to your dream job with our intelligent AI assistant.',
      lottieAsset: 'assets/lottie/resume_creation.json',
      backgroundColor: AppColors.primary,
      secondaryColor: AppColors.primaryLight,
    ),
    OnboardingSlide(
      title: 'AI-Powered Suggestions',
      subtitle: 'Intelligent Content Generation',
      description:
          'Get personalized resume content suggestions based on your skills, experience, and target job roles.',
      lottieAsset: 'assets/lottie/ai_brain.json',
      backgroundColor: AppColors.secondary,
      secondaryColor: AppColors.secondaryLight,
    ),
    OnboardingSlide(
      title: 'Professional Templates',
      subtitle: 'Beautiful & Modern Designs',
      description:
          'Choose from multiple professionally designed templates that make your resume stand out.',
      lottieAsset: 'assets/lottie/templates.json',
      backgroundColor: AppColors.accent,
      secondaryColor: AppColors.accentLight,
    ),
    OnboardingSlide(
      title: 'LinkedIn Integration',
      subtitle: 'Quick Profile Import',
      description:
          'Import your LinkedIn profile data instantly and export your resume as a professional PDF.',
      lottieAsset: 'assets/lottie/linkedin_integration.json',
      backgroundColor: AppColors.info,
      secondaryColor: AppColors.primary,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _startAutoScroll();
    _animationController.forward();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_userInteracted) {
        _nextPage();
      }
    });
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _currentPage++;
    } else {
      _currentPage = 0; // Loop back to first slide
    }
    
    _pageController.animateToPage(
      _currentPage,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _stopAutoScroll() {
    _userInteracted = true;
    _autoScrollTimer?.cancel();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: _stopAutoScroll,
        onPanStart: (_) => _stopAutoScroll(),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _slides[_currentPage].backgroundColor,
                _slides[_currentPage].secondaryColor,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Skip Button
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Logo
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.background.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          child: const Icon(
                            FontAwesomeIcons.file,
                            color: AppColors.textInverse,
                            size: 20,
                          ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'ResumeAI',
                            style: AppTheme.h5.copyWith(
                              color: AppColors.textInverse,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      // Skip Button
                      TextButton(
                        onPressed: () {
                          _stopAutoScroll();
                          context.go('/auth');
                        },
                        child: Text(
                          'Skip',
                          style: AppTheme.body1.copyWith(
                            color: AppColors.textInverse.withOpacity(0.8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // PageView
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    itemCount: _slides.length,
                    itemBuilder: (context, index) {
                      return _buildSlide(_slides[index]);
                    },
                  ),
                ),
                
                // Bottom Section
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Page Indicators
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _slides.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: _currentPage == index ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _currentPage == index
                                  ? AppColors.textInverse
                                  : AppColors.textInverse.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      
                      // Get Started Button
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              _stopAutoScroll();
                              context.go('/auth');
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.textInverse,
                              foregroundColor: _slides[_currentPage].backgroundColor,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Get Started',
                                  style: AppTheme.button.copyWith(
                                    color: _slides[_currentPage].backgroundColor,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  FontAwesomeIcons.arrowRight,
                                  size: 16,
                                  color: _slides[_currentPage].backgroundColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(OnboardingSlide slide) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          
          // Lottie Animation
          Expanded(
            flex: 3,
            child: Center(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  color: AppColors.textInverse.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: _buildLottieAnimation(slide.lottieAsset),
              ),
            ),
          ),
          
          // Content
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  
                  // Title with Animation
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 500),
                    style: AppTheme.h2.copyWith(
                      color: AppColors.textInverse,
                      fontWeight: FontWeight.w700,
                    ),
                    child: AnimatedTextKit(
                      animatedTexts: [
                        TypewriterAnimatedText(
                          slide.title,
                          textAlign: TextAlign.center,
                          speed: const Duration(milliseconds: 50),
                        ),
                      ],
                      totalRepeatCount: 1,
                      displayFullTextOnTap: true,
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Subtitle
                  Text(
                    slide.subtitle,
                    textAlign: TextAlign.center,
                    style: AppTheme.h6.copyWith(
                      color: AppColors.textInverse.withOpacity(0.9),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Description
                  Text(
                    slide.description,
                    textAlign: TextAlign.center,
                    style: AppTheme.body1.copyWith(
                      color: AppColors.textInverse.withOpacity(0.8),
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLottieAnimation(String assetPath) {
    // For now, we'll use placeholder animations
    // In a real app, you would have actual Lottie files
    return Container(
      width: 260,
      height: 260,
      decoration: BoxDecoration(
        color: AppColors.textInverse.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _getIconForAsset(assetPath),
            size: 80,
            color: AppColors.textInverse.withOpacity(0.9),
          ),
          const SizedBox(height: 16),
          Container(
            width: 120,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textInverse.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
            child: AnimatedContainer(
              duration: const Duration(seconds: 1),
              width: 120 * ((_currentPage + 1) / _slides.length),
              decoration: BoxDecoration(
                color: AppColors.textInverse,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIconForAsset(String assetPath) {
    if (assetPath.contains('resume_creation')) {
      return FontAwesomeIcons.file;
    } else if (assetPath.contains('ai_brain')) {
      return FontAwesomeIcons.brain;
    } else if (assetPath.contains('templates')) {
      return FontAwesomeIcons.layerGroup;
    } else if (assetPath.contains('linkedin_integration')) {
      return FontAwesomeIcons.linkedin;
    }
    return FontAwesomeIcons.star;
  }
}

class OnboardingSlide {
  final String title;
  final String subtitle;
  final String description;
  final String lottieAsset;
  final Color backgroundColor;
  final Color secondaryColor;

  OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.lottieAsset,
    required this.backgroundColor,
    required this.secondaryColor,
  });
}