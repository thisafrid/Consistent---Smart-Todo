import 'package:flutter/material.dart';
import 'quick_add_theme.dart';

class QuickAddToolbar extends StatelessWidget {
  final VoidCallback onDateTap;
  final VoidCallback onPriorityTap;
  final VoidCallback onDetailsTap;
  final VoidCallback? onTagsTap;
  final VoidCallback? onProjectTap;
  final VoidCallback onSendTap;
  final bool isSending;
  final bool canSend;
  final bool isSuccess;

  const QuickAddToolbar({
    super.key,
    required this.onDateTap,
    required this.onPriorityTap,
    required this.onDetailsTap,
    this.onTagsTap,
    this.onProjectTap,
    required this.onSendTap,
    this.isSending = false,
    this.canSend = false,
    this.isSuccess = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 4, // Reduce padding to align with input
        vertical: 4,
      ),
      child: Row(
        children: [
          // Action Icons
          _ToolbarIcon(
            icon: Icons.segment, // Details (3 lines)
            tooltip: 'Add Details',
            onTap: onDetailsTap,
          ),
          const SizedBox(width: 8),
          _ToolbarIcon(
            icon: Icons.access_time_rounded, // Date (Clock)
            tooltip: 'Date & Time',
            onTap: onDateTap,
          ),
          const SizedBox(width: 8),
          _ToolbarIcon(
            icon: Icons.star_border_rounded, // Priority (Star)
            tooltip: 'Starred',
            onTap: onPriorityTap,
          ),
          // We removed Tags and Project icons to match Google Tasks

          const Spacer(),

          // Save Button (Text)
          TextButton(
            onPressed: canSend && !isSending && !isSuccess ? onSendTap : null,
            style: TextButton.styleFrom(
              foregroundColor: canSend ? QuickAddColors.primary : Colors.grey,
              textStyle: QuickAddTypography.buttonPrimary.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: child,
              ),
              child: isSuccess
                  ? const Icon(
                      Icons.check_rounded,
                      key: ValueKey('success'),
                      color: Color(0xFF4CAF50),
                      size: 24,
                    )
                  : isSending
                      ? SizedBox(
                          key: const ValueKey('loading'),
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: QuickAddColors.primary,
                          ),
                        )
                      : const Text('Save', key: ValueKey('save')),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ToolbarIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      color: QuickAddColors.textSecondary(context),
      tooltip: tooltip,
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      iconSize: 26, // Slightly larger
    );
  }
}
