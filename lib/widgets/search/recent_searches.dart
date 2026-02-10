import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/search_provider.dart';

import '../../screens/home/home_theme.dart';

class RecentSearches extends ConsumerWidget {
  const RecentSearches({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Filter out any potential empty strings to be safe
    final history = ref.watch(searchHistoryProvider)
        .where((s) => s.trim().isNotEmpty)
        .toList();

    return Material(
      color: HomeColors.background(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recent Searches Section (only when has history)
            if (history.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Searches',
                      style: HomeTypography.sectionTitle.copyWith(
                        color: HomeColors.textSecondary(context),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        ref.read(searchHistoryProvider.notifier).clearHistory();
                      },
                      child: Text(
                        'Clear All',
                        style: HomeTypography.sectionTitle.copyWith(
                          color: HomeColors.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Use Column instead of ListView to avoid internal padding/gap issues
              Padding(
                 padding: const EdgeInsets.symmetric(horizontal: 16),
                 child: Column(
                  children: history.take(5).map((term) {
                    return _buildHistoryItem(context, ref, term);
                  }).toList(),
                ),
              ),
            ],

            // Empty state when no history
            if (history.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 100, left: 32, right: 32),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: HomeColors.surface(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.search_rounded,
                          size: 48,
                          color: HomeColors.primary.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Search your tasks',
                        style: HomeTypography.appBarTitle.copyWith(
                          fontSize: 20,
                          color: HomeColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Find by title, priority, or #tags',
                        textAlign: TextAlign.center,
                        style: HomeTypography.taskSubtitle.copyWith(
                          fontSize: 14,
                          color: HomeColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(BuildContext context, WidgetRef ref, String term) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: HomeColors.surface(context),
        borderRadius: HomeRadius.taskItem,
        border: Border.all(
          color: HomeColors.border(context).withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _applySearch(ref, term),
          borderRadius: HomeRadius.taskItem,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.history,
                  color: HomeColors.textSecondary(context),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    term,
                    style: HomeTypography.taskTitle.copyWith(
                      color: HomeColors.textPrimary(context),
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    ref.read(searchHistoryProvider.notifier).removeSearch(term);
                  },
                  child: Icon(
                    Icons.close,
                    size: 18,
                    color: HomeColors.textSecondary(context).withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _applySearch(WidgetRef ref, String query) {
    ref.read(searchQueryProvider.notifier).state = 
        ref.read(searchQueryProvider).copyWith(query: query);
    
    // Add to history (moves to top)
    ref.read(searchHistoryProvider.notifier).addSearch(query);
  }
}
