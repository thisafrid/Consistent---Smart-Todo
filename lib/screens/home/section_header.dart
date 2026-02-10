/// Section Header Widget
///
/// Displays a section title (e.g., "TODAY") with a task count badge.
library;

import 'package:flutter/material.dart';
import 'home_theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const SectionHeader({
    super.key,
    required this.title,
    this.count = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: HomeSpacing.sectionPadding,
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: HomeTypography.sectionTitle.copyWith(
              color: HomeColors.textSecondary(context),
            ),
          ),
          const SizedBox(width: HomeSpacing.sm),
          
          if (count > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: HomeColors.primary.withValues(alpha: 0.1),
                borderRadius: HomeRadius.badge,
              ),
              child: Text(
                count.toString(),
                style: HomeTypography.badgeText.copyWith(
                  color: HomeColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
