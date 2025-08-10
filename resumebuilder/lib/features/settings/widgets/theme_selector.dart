import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';

class ThemeSelector extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool) onThemeChanged;

  const ThemeSelector({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  State<ThemeSelector> createState() => _ThemeSelectorState();
}

class _ThemeSelectorState extends State<ThemeSelector>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadowLight,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        FontAwesomeIcons.palette,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Theme',
                            style: AppTheme.body1.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Choose your preferred theme',
                            style: AppTheme.caption.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Theme Options
                Row(
                  children: [
                    // Light Theme Option
                    Expanded(
                      child: _buildThemeOption(
                        isSelected: !widget.isDarkMode,
                        icon: FontAwesomeIcons.sun,
                        label: 'Light',
                        description: 'Clean & bright',
                        colors: [AppColors.background, AppColors.backgroundSecondary],
                        onTap: () => _handleThemeChange(false),
                      ),
                    ),
                    
                    const SizedBox(width: 12),
                    
                    // Dark Theme Option
                    Expanded(
                      child: _buildThemeOption(
                        isSelected: widget.isDarkMode,
                        icon: FontAwesomeIcons.moon,
                        label: 'Dark',
                        description: 'Easy on eyes',
                        colors: [AppColors.dark, AppColors.darkSecondary],
                        onTap: () => _handleThemeChange(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildThemeOption({
    required bool isSelected,
    required IconData icon,
    required String label,
    required String description,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      onTapDown: (_) => _animationController.forward(),
      onTapUp: (_) => _animationController.reverse(),
      onTapCancel: () => _animationController.reverse(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.primary.withOpacity(0.1)
              : AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected 
                ? AppColors.primary
                : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            // Theme Preview
            Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.border.withOpacity(0.5),
                ),
              ),
              child: Stack(
                children: [
                  // Mini UI elements to represent the theme
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      width: 20,
                      height: 3,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : AppColors.textTertiary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 15,
                    left: 8,
                    child: Container(
                      width: 30,
                      height: 2,
                      decoration: BoxDecoration(
                        color: (isSelected ? AppColors.primary : AppColors.textTertiary).withOpacity(0.6),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(
                      icon,
                      size: 16,
                      color: isSelected ? AppColors.primary : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Theme Info
            Text(
              label,
              style: AppTheme.body2.copyWith(
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              description,
              style: AppTheme.caption.copyWith(
                color: isSelected 
                    ? AppColors.primary.withOpacity(0.8)
                    : AppColors.textTertiary,
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Selection Indicator
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.primary : AppColors.border,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Icon(
                      FontAwesomeIcons.check,
                      size: 8,
                      color: AppColors.textInverse,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  void _handleThemeChange(bool isDarkMode) {
    if (widget.isDarkMode != isDarkMode) {
      widget.onThemeChanged(isDarkMode);
      
      // Add haptic feedback
      // HapticFeedback.lightImpact();
    }
  }
}