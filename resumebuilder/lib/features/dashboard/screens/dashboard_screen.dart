import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';
import 'package:smart_resume_builder/core/services/firebase_service.dart';
import 'package:smart_resume_builder/features/dashboard/widgets/dashboard_header.dart';
import 'package:smart_resume_builder/features/dashboard/widgets/feature_card.dart';
import 'package:smart_resume_builder/features/dashboard/widgets/recent_resumes_section.dart';
import 'package:smart_resume_builder/features/dashboard/widgets/stats_card.dart';
import 'package:smart_resume_builder/features/resume_builder/screens/resume_builder_screen.dart';
import 'package:smart_resume_builder/features/templates/screens/templates_screen.dart';
import 'package:smart_resume_builder/features/profile/screens/profile_screen.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  final PageController _pageController = PageController();
  Map<String, dynamic>? _userProfile;
  List<Map<String, dynamic>> _recentResumes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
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
    
    _loadUserData();
    _animationController.forward();
  }

  Future<void> _loadUserData() async {
    final firebaseService = context.read<FirebaseService>();
    
    try {
      // Load user profile
      final profile = await firebaseService.getUserProfile();
      
      // Load recent resumes
      final resumes = await firebaseService.getUserResumes();
      
      if (!mounted) return;
      setState(() {
        _userProfile = profile;
        _recentResumes = resumes.take(3).toList(); // Show only 3 recent resumes
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundTertiary,
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          children: [
            _buildDashboardTab(),
            const TemplatesScreen(),
            const ResumeBuilderScreen(),
            const ProfileScreen(),
            _buildSettingsTab(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildDashboardTab() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Header
            DashboardHeader(
              onProfileTap: () => _navigateToPage(3),
            ),
            
            const SizedBox(height: 24),
            
            // Stats Cards
            AnimationLimiter(
              child: Row(
                children: AnimationConfiguration.toStaggeredList(
                  duration: const Duration(milliseconds: 600),
                  childAnimationBuilder: (widget) => SlideAnimation(
                    horizontalOffset: 50.0,
                    child: FadeInAnimation(child: widget),
                  ),
                  children: [
                    Expanded(
                      child: StatsCard(
                        title: 'Total Resumes',
                        value: _recentResumes.length.toString(),
                        icon: FontAwesomeIcons.file,
                        gradient: AppColors.primaryGradient,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: StatsCard(
                        title: 'Profile Score',
                        value: '85%',
                        icon: FontAwesomeIcons.chartLine,
                        gradient: AppColors.secondaryGradient,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Feature Cards
            AnimationLimiter(
              child: Column(
                children: AnimationConfiguration.toStaggeredList(
                  duration: const Duration(milliseconds: 600),
                  childAnimationBuilder: (widget) => SlideAnimation(
                    verticalOffset: 30.0,
                    child: FadeInAnimation(child: widget),
                  ),
                  children: [
                    FeatureCard(
                      title: 'Complete Profile',
                      subtitle: 'Build your professional profile',
                      description: 'Add your personal information, experience, education, and skills to create a comprehensive profile.',
                      icon: FontAwesomeIcons.userCheck,
                      gradient: AppColors.primaryGradient,
                      onTap: () => _navigateToPage(3),
                    ),
                    const SizedBox(height: 16),
                    FeatureCard(
                      title: 'Build Resume',
                      subtitle: 'Create stunning resumes with AI',
                      description: 'Use our intelligent chat-based resume builder to create professional resumes tailored to your needs.',
                      icon: FontAwesomeIcons.magic,
                      gradient: AppColors.accentGradient,
                      onTap: () => _navigateToPage(2),
                    ),
                    const SizedBox(height: 16),
                    FeatureCard(
                      title: 'Browse Templates',
                      subtitle: 'Professional designs',
                      description: 'Choose from a variety of professionally designed templates that suit your style and industry.',
                      icon: FontAwesomeIcons.layerGroup,
                      gradient: AppColors.secondaryGradient,
                      onTap: () => _navigateToPage(1),
                    ),
                    const SizedBox(height: 16),
                    FeatureCard(
                      title: 'AI Suggestions',
                      subtitle: 'Smart content recommendations',
                      description: 'Get personalized content suggestions based on your profile and target job roles.',
                      icon: FontAwesomeIcons.brain,
                      gradient: LinearGradient(
                        colors: [AppColors.info, AppColors.accent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      onTap: () => context.go('/suggestions'),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Recent Resumes Section
            if (_recentResumes.isNotEmpty)
              RecentResumesSection(
                resumes: _recentResumes,
                onViewAll: () => _navigateToPage(2),
                onResumeTap: (resumeId) {
                  context.go('/resume-builder?id=$resumeId');
                },
              ),
            
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Settings',
            style: AppTheme.h3,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () async {
              final authService = context.read<AuthService>();
              await authService.signOut();
              context.go('/auth');
            },
            icon: const Icon(FontAwesomeIcons.signOut),
            label: const Text('Sign Out'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textInverse,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowMedium,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: FontAwesomeIcons.house,
                label: 'Home',
                index: 0,
                isSelected: _currentIndex == 0,
              ),
              _buildNavItem(
                icon: FontAwesomeIcons.layerGroup,
                label: 'Templates',
                index: 1,
                isSelected: _currentIndex == 1,
              ),
              _buildNavItem(
                icon: FontAwesomeIcons.plus,
                label: 'Create',
                index: 2,
                isSelected: _currentIndex == 2,
                isCenter: true,
              ),
              _buildNavItem(
                icon: FontAwesomeIcons.user,
                label: 'Profile',
                index: 3,
                isSelected: _currentIndex == 3,
              ),
              _buildNavItem(
                icon: FontAwesomeIcons.gear,
                label: 'Settings',
                index: 4,
                isSelected: _currentIndex == 4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
    required bool isSelected,
    bool isCenter = false,
  }) {
    return GestureDetector(
      onTap: () => _navigateToPage(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(isCenter ? 12 : 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? (isCenter ? AppColors.primaryGradient : null)
              : null,
          color: isSelected && !isCenter
              ? AppColors.primary.withOpacity(0.1)
              : null,
          borderRadius: BorderRadius.circular(isCenter ? 20 : 12),
          boxShadow: isSelected && isCenter
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: isCenter ? 24 : 20,
              color: isSelected
                  ? (isCenter ? AppColors.textInverse : AppColors.primary)
                  : AppColors.textTertiary,
            ),
            if (!isCenter) ...[
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTheme.caption.copyWith(
                  color: isSelected ? AppColors.primary : AppColors.textTertiary,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _navigateToPage(int index) {
    setState(() {
      _currentIndex = index;
      _pageController.jumpToPage(index);
    });
  }
}