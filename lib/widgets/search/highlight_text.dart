import 'package:flutter/material.dart';

/// A widget that renders text with specific parts highlighted.
class HighlightText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle style;
  final TextStyle highlightStyle;
  final bool caseSensitive;

  const HighlightText({
    super.key,
    required this.text,
    required this.query,
    required this.style,
    required this.highlightStyle,
    this.caseSensitive = false,
  });

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) {
      return Text(text, style: style);
    }

    final spans = <InlineSpan>[];
    final normalizedText = caseSensitive ? text : text.toLowerCase();
    final normalizedQuery = caseSensitive ? query : query.toLowerCase();
    int start = 0;
    int indexOfHighlight;

    while (true) {
      indexOfHighlight = normalizedText.indexOf(normalizedQuery, start);
      if (indexOfHighlight < 0) {
        // No more matches
        if (start < text.length) {
          spans.add(TextSpan(text: text.substring(start), style: style));
        }
        break;
      }

      // Add text before highlight
      if (indexOfHighlight > start) {
        spans.add(TextSpan(text: text.substring(start, indexOfHighlight), style: style));
      }

      // Add highlighted text
      spans.add(TextSpan(
        text: text.substring(indexOfHighlight, indexOfHighlight + query.length),
        style: highlightStyle,
      ));

      start = indexOfHighlight + query.length;
    }

    return RichText(
      text: TextSpan(children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
