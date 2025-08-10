import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:intl/intl.dart';

class RecentResumesSection extends StatelessWidget {
  final List<Map<String, dynamic>> resumes;
  final VoidCallback onViewAll;
  final Function(String) onResumeTap;

  const RecentResumesSection({
    super.key,
    required this.resumes,
    required this.onViewAll,
    required this.onResumeTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Resumes',
              style: AppTheme.h5.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: onViewAll,
              child: Text(
                'View All',
                style: AppTheme.body2.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 16),
        
        // Resume Cards
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: resumes.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final resume = resumes[index];
            return _buildResumeCard(resume);
          },
        ),
      ],
    );
  }

  Widget _buildResumeCard(Map<String, dynamic> resume) {
    final title = resume['title'] ?? 'Untitled Resume';
    final template = resume['template'] ?? 'Professional';
    final lastModified = resume['updatedAt'];
    
    String formattedDate = 'Unknown';
    if (lastModified != null) {
      try {
        final date = lastModified.toDate();
        formattedDate = DateFormat('MMM d, y').format(date);
      } catch (e) {
        formattedDate = 'Unknown';
      }
    }

    return GestureDetector(
      onTap: () => onResumeTap(resume['id']),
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
        child: Row(
          children: [
            // Resume Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                FontAwesomeIcons.file,
                color: AppColors.textInverse,
                size: 20,
              ),
            ),
            
            const SizedBox(width: 16),
            
            // Resume Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body1.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    template,
                    style: AppTheme.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Modified $formattedDate',
                    style: AppTheme.caption.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            
            // Action Buttons
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () {
                    // TODO: Implement preview
                  },
                  icon: Icon(
                    FontAwesomeIcons.eye,
                    color: AppColors.textTertiary,
                    size: 16,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    // TODO: Implement more options
                  },
                  icon: Icon(
                    FontAwesomeIcons.ellipsisVertical,
                    color: AppColors.textTertiary,
                    size: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}