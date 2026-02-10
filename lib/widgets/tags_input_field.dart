/// Tags Input Field Widget
///
/// A widget for managing task tags with chip display and autocomplete.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Input field for adding and removing tags
class TagsInputField extends StatefulWidget {
  final List<String> tags;
  final ValueChanged<List<String>> onTagsChanged;
  final List<String> suggestions;

  const TagsInputField({
    super.key,
    required this.tags,
    required this.onTagsChanged,
    this.suggestions = const [],
  });

  @override
  State<TagsInputField> createState() => _TagsInputFieldState();
}

class _TagsInputFieldState extends State<TagsInputField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _showSuggestions = false;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _addTag(String tag) {
    // Clean the tag (remove # prefix if present, trim whitespace)
    String cleanTag = tag.trim();
    if (cleanTag.startsWith('#')) {
      cleanTag = cleanTag.substring(1);
    }
    cleanTag = cleanTag.trim();

    // Don't add empty or duplicate tags
    if (cleanTag.isEmpty || widget.tags.contains(cleanTag)) {
      _controller.clear();
      return;
    }

    HapticFeedback.selectionClick();
    final newTags = [...widget.tags, cleanTag];
    widget.onTagsChanged(newTags);
    _controller.clear();
    setState(() {
      _showSuggestions = false;
    });
  }

  void _removeTag(String tag) {
    HapticFeedback.lightImpact();
    final newTags = widget.tags.where((t) => t != tag).toList();
    widget.onTagsChanged(newTags);
  }

  List<String> get _filteredSuggestions {
    final query = _controller.text.toLowerCase().replaceFirst('#', '');
    if (query.isEmpty) return [];
    
    return widget.suggestions
        .where((s) => 
            s.toLowerCase().contains(query) && 
            !widget.tags.contains(s))
        .take(5)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Existing tags
        if (widget.tags.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.tags.map((tag) => _TagChip(
              tag: tag,
              onRemove: () => _removeTag(tag),
            )).toList(),
          ),
          const SizedBox(height: 12),
        ],
        
        // Input field
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _focusNode.hasFocus
                  ? Theme.of(context).primaryColor
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  decoration: const InputDecoration(
                    hintText: 'Add tag...',
                    border: InputBorder.none,
                    prefixIcon: Icon(Icons.add, size: 20, color: Colors.grey),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                  ),
                  textInputAction: TextInputAction.done,
                  onChanged: (value) {
                    setState(() {
                      _showSuggestions = value.isNotEmpty;
                    });
                  },
                  onSubmitted: _addTag,
                ),
              ),
              if (_controller.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.arrow_upward_rounded),
                  onPressed: () => _addTag(_controller.text),
                  color: Theme.of(context).primaryColor,
                  tooltip: 'Add tag',
                ),
            ],
          ),
        ),
        
        // Suggestions
        if (_showSuggestions && _filteredSuggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.grey.shade900
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _filteredSuggestions.map((suggestion) {
                return InkWell(
                  onTap: () => _addTag(suggestion),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.tag,
                          size: 18,
                          color: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          suggestion,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  final String tag;
  final VoidCallback onRemove;

  const _TagChip({
    required this.tag,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '#$tag',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close,
                size: 14,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Read-only tag display
class TagsList extends StatelessWidget {
  final List<String> tags;
  final int maxVisible;

  const TagsList({
    super.key,
    required this.tags,
    this.maxVisible = 3,
  });

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();

    final visibleTags = tags.take(maxVisible).toList();
    final remainingCount = tags.length - maxVisible;
    final primaryColor = Theme.of(context).primaryColor;

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        ...visibleTags.map((tag) => Text(
          '#$tag',
          style: TextStyle(
            color: primaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        )),
        if (remainingCount > 0)
          Text(
            '+$remainingCount',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}
