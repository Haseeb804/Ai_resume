import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';

import 'package:provider/provider.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/api_service.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';

class DashboardHeader extends StatefulWidget {
  final VoidCallback onProfileTap;

  const DashboardHeader({
    super.key,
    required this.onProfileTap,
  });

  @override
  State<DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends State<DashboardHeader> {
  Map<String, dynamic>? _userProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final apiService = context.read<ApiService>();
    final authService = context.read<AuthService>();

    try {
      // First get user info from auth service (Firebase user)
      final user = authService.user;
      if (user != null) {
        setState(() {
          _userProfile = {
            'full_name': user.displayName ?? 'User',
            'email': user.email ?? '',
            'profile_picture_url': user.photoURL ?? '',
          };
          _isLoading = false;
        });
      }

      // Then fetch full profile from backend API
      final response = await apiService.getUserProfile();

      if (response != null && response['success'] == true) {
        final profile = response['profile'];
        setState(() {
          _userProfile = {
            'full_name': profile['full_name'] ?? user?.displayName ?? 'User',
            'email': profile['email'] ?? user?.email ?? '',
            'profile_picture_url': profile['profile_picture_url'] ?? user?.photoURL ?? '',
            'phone': profile['phone'],
            'location': profile['location'],
            'linkedin_url': profile['linkedin_url'],
            'github_url': profile['github_url'],
            'summary': profile['summary'],
            'skills': profile['skills'] ?? [],
            'experience': profile['experience'] ?? [],
            'education': profile['education'] ?? [],
            'projects': profile['projects'] ?? [],
            'languages': profile['languages'] ?? [],
            'certifications': profile['certifications'] ?? [],
            'profile_completed': profile['profile_completed'] ?? false,
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user profile: $e');
      
      // Fallback to Firebase user data if API fails
      final user = authService.user;
      if (user != null) {
        setState(() {
          _userProfile = {
            'full_name': user.displayName ?? 'User',
            'email': user.email ?? '',
            'profile_picture_url': user.photoURL ?? '',
          };
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else {
      return 'Good Evening';
    }
  }

  String _getUserName() {
    return _userProfile?['full_name'] ?? 'User';
  }

  String _getInitials() {
    final name = _getUserName();
    final words = name.split(' ');
    if (words.length >= 2) {
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    } else if (words.isNotEmpty) {
      return words.first[0].toUpperCase();
    }
    return 'U';
  }

  Widget _buildInitialsAvatar() {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.textInverse.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.textInverse.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          _getInitials(),
          style: AppTheme.h6.copyWith(
            color: AppColors.textInverse,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    final profilePictureUrl = _userProfile?['profile_picture_url'];
    
    return GestureDetector(
      onTap: widget.onProfileTap,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: AppColors.textInverse.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.textInverse.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: (profilePictureUrl != null && profilePictureUrl.isNotEmpty)
            ? ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network(
                  profilePictureUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _buildInitialsAvatar(),
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                            : null,
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.textInverse),
                      ),
                    );
                  },
                ),
              )
            : _buildInitialsAvatar(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                // User Avatar
                _buildAvatarSection(),

                const SizedBox(width: 16),

                // Greeting and Name
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getGreeting(),
                        style: AppTheme.body2.copyWith(
                          color: AppColors.textInverse.withOpacity(0.8),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getUserName(),
                        style: AppTheme.h5.copyWith(
                          color: AppColors.textInverse,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ready to build your next resume?',
                        style: AppTheme.caption.copyWith(
                          color: AppColors.textInverse.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),

                // Notification Bell
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.textInverse.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    onPressed: () {
                      // TODO: Implement notifications
                    },
                    icon: Icon(
                      Icons.notifications,
                      size: 18,
                      color: AppColors.textInverse.withOpacity(0.9),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}