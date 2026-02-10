import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/search_query.dart';
import '../../providers/search_provider.dart';

class SearchBarWidget extends ConsumerStatefulWidget {
  final VoidCallback onCancel;
  final bool isExpanded;

  const SearchBarWidget({
    super.key,
    required this.onCancel,
    this.isExpanded = false,
  });

  @override
  ConsumerState<SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends ConsumerState<SearchBarWidget> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchQueryProvider).query);
    
    // Auto-focus if expanded initially
    if (widget.isExpanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusNode.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(SearchBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExpanded && !oldWidget.isExpanded) {
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(searchQueryProvider.notifier).state = 
          ref.read(searchQueryProvider).copyWith(query: value);
      
      // Add to history if non-empty and user pauses (optional, usually history is on "enter" or explicit action)
      // but requirements say "save search history", usually implies successful search or tapping a result.
      // We'll leave it to "Enter" or "Tap Result" for now to avoid spam.
    });
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(searchQueryProvider.notifier).state = const SearchQuery();
    // Don't close, just clear
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      height: 56,
      decoration: BoxDecoration(
        color: widget.isExpanded 
            ? theme.colorScheme.surfaceContainerHighest 
            : Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        boxShadow: widget.isExpanded 
            ? [
                BoxShadow(
                  color: theme.colorScheme.shadow.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )
              ] 
            : [],
      ),
      child: widget.isExpanded
          ? _buildExpandedBar(theme)
          : const SizedBox.shrink(), // Collapsed state handled by parent (icon)
    );
  }

  Widget _buildExpandedBar(ThemeData theme) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(20 * (1 - value), 0),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Row(
          children: [
            IconButton(
               icon: const Icon(Icons.arrow_back),
               color: theme.colorScheme.onSurfaceVariant,
               onPressed: widget.onCancel,
               tooltip: 'Back',
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: 'Search tasks...',
                  border: InputBorder.none,
                  hintStyle: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
                    fontSize: 18,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 18,
                  color: theme.colorScheme.onSurface,
                ),
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  if (value.isNotEmpty) {
                    ref.read(searchHistoryProvider.notifier).addSearch(value);
                  }
                },
              ),
            ),
            if (_controller.text.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: _clearSearch,
                color: theme.colorScheme.onSurfaceVariant,
                tooltip: 'Clear',
              ),
          ],
        ),
      ),
    );
  }
}
