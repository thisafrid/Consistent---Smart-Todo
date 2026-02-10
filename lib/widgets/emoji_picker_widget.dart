import 'package:flutter/material.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';

/// A themed emoji picker widget that integrates with the app's design
class EmojiPickerWidget extends StatelessWidget {
  final Function(String) onEmojiSelected;

  const EmojiPickerWidget({
    super.key,
    required this.onEmojiSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return EmojiPicker(
      onEmojiSelected: (category, emoji) {
        onEmojiSelected(emoji.emoji);
      },
      config: Config(
        height: 400,
        checkPlatformCompatibility: true,
        emojiViewConfig: EmojiViewConfig(
          columns: 7,
          emojiSizeMax: 28,
          verticalSpacing: 0,
          horizontalSpacing: 0,
          gridPadding: EdgeInsets.zero,
          backgroundColor: colorScheme.surface,
          buttonMode: ButtonMode.MATERIAL,
          replaceEmojiOnLimitExceed: false,
        ),
        categoryViewConfig: CategoryViewConfig(
          initCategory: Category.SMILEYS,
          backgroundColor: colorScheme.surface,
          iconColor: colorScheme.onSurfaceVariant,
          iconColorSelected: colorScheme.primary,
          indicatorColor: colorScheme.primary,
          dividerColor: colorScheme.outlineVariant,
          categoryIcons: const CategoryIcons(
            recentIcon: Icons.access_time,
            smileyIcon: Icons.emoji_emotions_outlined,
            animalIcon: Icons.pets_outlined,
            foodIcon: Icons.restaurant_outlined,
            activityIcon: Icons.sports_soccer_outlined,
            travelIcon: Icons.flight_outlined,
            objectIcon: Icons.lightbulb_outline,
            symbolIcon: Icons.tag_outlined,
            flagIcon: Icons.flag_outlined,
          ),
        ),
        skinToneConfig: const SkinToneConfig(
          enabled: false,
        ),
      ),
    );
  }
}
