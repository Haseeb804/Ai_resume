import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';
import 'package:intl/intl.dart';

class UserInfoCard extends StatelessWidget {
  final Map<String, dynamic>? userProfile;
  final VoidCallback onEditProfile;

  const UserInfoCard({
    super.key,
    required this.userProfile,
    required this.onEditProfile,
  });

  String _getInitials() {
    final name = userProfile?['fullName'] ?? 'User';
    final words = name.split(' ');
    if (words.length >= 2) {
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    } else if (words.isNotEmpty) {
      return words.first[0].toUpperCase();
    }
    return 'U';
  }

  String _formatDate(dynamic timestamp) {
    try {
      if (timestamp != null) {
        final date = timestamp.toDate();
        return DateFormat('MMM d, y').format(date);
      }
    } catch (e) {
      // Handle any date parsing errors
    }
    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final user = authService.user;
    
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
      child: Column(
        children: [
          // User Avatar and Basic Info
          Row(
            children: [
              // Avatar
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: AppColors.textInverse.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.textInverse.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: user?.photoURL != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.network(
                          user!.photoURL!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _buildInitialsAvatar(),
                        ),
                      )
                    : _buildInitialsAvatar(),
              ),
              
              const SizedBox(width: 16),
              
              // User Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userProfile?['fullName'] ?? user?.displayName ?? 'User',
                      style: AppTheme.h5.copyWith(
                        color: AppColors.textInverse,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? 'No email',
                      style: AppTheme.body2.copyWith(
                        color: AppColors.textInverse.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildUserBadge(),
                  ],
                ),
              ),
              
              // Edit Button
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.textInverse.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: onEditProfile,
                  icon: Icon(
                    FontAwesomeIcons.userPen,
                    size: 16,
                    color: AppColors.textInverse.withOpacity(0.9),
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Divider
          Container(
            height: 1,
            color: AppColors.textInverse.withOpacity(0.2),
          ),
          
          const SizedBox(height: 20),
          
          // Account Information
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  icon: FontAwesomeIcons.calendar,
                  label: 'Member Since',
                  value: _formatDate(userProfile?['createdAt']),
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: AppColors.textInverse.withOpacity(0.2),
              ),
              Expanded(
                child: _buildInfoItem(
                  icon: FontAwesomeIcons.fileUser,
                  label: 'Resumes',
                  value: '${(userProfile?['resumes'] as List?)?.length ?? 0}',
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Login Method
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  icon: _getProviderIcon(),
                  label: 'Login Method',
                  value: _getProviderName(),
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: AppColors.textInverse.withOpacity(0.2),
              ),
              Expanded(
                child: _buildInfoItem(
                  icon: FontAwesomeIcons.shield,
                  label: 'Verified',
                  value: user?.emailVerified == true ? 'Yes' : 'No',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInitialsAvatar() {
    return Center(
      child: Text(
        _getInitials(),
        style: AppTheme.h5.copyWith(
          color: AppColors.textInverse,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildUserBadge() {
    final isProfileComplete = userProfile?['profileCompleted'] == true;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isProfileComplete 
            ? AppColors.success.withOpacity(0.2)
            : AppColors.warning.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isProfileComplete 
              ? AppColors.success.withOpacity(0.3)
              : AppColors.warning.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isProfileComplete 
                ? FontAwesomeIcons.circleCheck
                : FontAwesomeIcons.circleExclamation,
            size: 12,
            color: isProfileComplete 
                ? AppColors.success
                : AppColors.warning,
          ),
          const SizedBox(width: 4),
          Text(
            isProfileComplete ? 'Complete' : 'Incomplete',
            style: AppTheme.caption.copyWith(
              color: isProfileComplete 
                  ? AppColors.success
                  : AppColors.warning,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppColors.textInverse.withOpacity(0.7),
          size: 16,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTheme.caption.copyWith(
            color: AppColors.textInverse.withOpacity(0.7),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.body2.copyWith(
            color: AppColors.textInverse,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  IconData _getProviderIcon() {
    // Note: In a real app, you'd check the user's provider data
    // For now, we'll assume Google if photo URL exists, otherwise email
    return userProfile?['photoURL'] != null 
        ? FontAwesomeIcons.google
        : FontAwesomeIcons.envelope;
  }

  String _getProviderName() {
    // Note: In a real app, you'd check the user's provider data
    // For now, we'll assume Google if photo URL exists, otherwise email
    return userProfile?['photoURL'] != null 
        ? 'Google'
        : 'Email';
  }
}