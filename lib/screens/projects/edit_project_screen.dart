import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import '../../models/project.dart';
import '../../providers/project_provider.dart';
import '../../widgets/color_picker.dart';
import '../../widgets/animations/confetti_overlay.dart';
import '../../utils/smooth_page_route.dart';

/// Full-screen Edit Project experience
/// Avoids modal barrier issues by using a proper page route
class EditProjectScreen extends ConsumerStatefulWidget {
  final Project? project;

  const EditProjectScreen({super.key, this.project});

  /// Navigate to the edit project screen
  static Future<void> show(BuildContext context, {Project? project}) {
    return Navigator.push(
      context,
      SlideUpPageRoute(
        page: EditProjectScreen(project: project),
      ),
    );
  }

  @override
  ConsumerState<EditProjectScreen> createState() => _EditProjectScreenState();
}

class _EditProjectScreenState extends ConsumerState<EditProjectScreen> {
  late TextEditingController _nameController;
  late Color _selectedColor;
  late String _selectedEmoji;
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  bool _emojiManuallyChanged = false;

  // Comprehensive keyword-to-emoji mapping (200+ keywords)
  static const Map<String, String> _keywordEmojiMap = {
    // Work & Business
    'work': '💼', 'business': '💼', 'office': '🏢', 'meeting': '📊',
    'project': '📁', 'task': '✅', 'deadline': '⏰', 'presentation': '📽️',
    'job': '💼', 'career': '📈', 'resume': '📄', 'interview': '🎤',
    'email': '📧', 'report': '📝', 'client': '🤝', 'team': '👥',
    'boss': '👔', 'manager': '👨‍💼', 'employee': '👷', 'salary': '💵',
    'contract': '📜', 'proposal': '📋', 'agenda': '📅', 'goals': '🎯',
    
    // Personal & Life
    'home': '🏠', 'family': '👨‍👩‍👧', 'personal': '👤', 'health': '🏥',
    'life': '🌟', 'daily': '📅', 'routine': '🔄', 'morning': '🌅',
    'evening': '🌆', 'night': '🌙', 'weekend': '🎉', 'birthday': '🎂',
    'anniversary': '💍', 'wedding': '💒', 'baby': '👶', 'kids': '👧',
    'children': '👦', 'parents': '👴', 'friends': '👫', 'love': '❤️',
    'relationship': '💕', 'date': '💑', 'self': '🧘', 'me': '🙋',
    
    // Fitness & Wellness
    'gym': '🏋️', 'fitness': '💪', 'workout': '🏃', 'yoga': '🧘',
    'running': '🏃', 'exercise': '💪', 'sports': '⚽', 'training': '🏋️',
    'cardio': '❤️‍🔥', 'weights': '🏋️', 'muscle': '💪', 'diet': '🥗',
    'nutrition': '🍎', 'calories': '🔥', 'steps': '👟', 'walk': '🚶',
    'swim': '🏊', 'swimming': '🏊', 'bike': '🚴', 'cycling': '🚴',
    'tennis': '🎾', 'basketball': '🏀', 'football': '🏈', 'soccer': '⚽',
    'golf': '⛳', 'boxing': '🥊', 'martial': '🥋', 'dance': '💃',
    'meditation': '🧘', 'mindfulness': '🧠', 'sleep': '😴', 'rest': '💤',
    
    // Food & Cooking
    'food': '🍎', 'cooking': '🍳', 'recipe': '📖', 'grocery': '🛒',
    'meal': '🍽️', 'kitchen': '🍳', 'baking': '🎂', 'restaurant': '🍴',
    'breakfast': '🥞', 'lunch': '🥪', 'dinner': '🍝', 'snack': '🍪',
    'coffee': '☕', 'tea': '🍵', 'drink': '🥤', 'water': '💧',
    'fruit': '🍇', 'vegetable': '🥦', 'meat': '🥩', 'fish': '🐟',
    'pizza': '🍕', 'burger': '🍔', 'pasta': '🍝', 'salad': '🥗',
    'cake': '🎂', 'dessert': '🍰', 'ice': '🍦', 'chocolate': '🍫',
    'wine': '🍷', 'beer': '🍺', 'cocktail': '🍸', 'juice': '🧃',
    
    // Learning & Education
    'study': '📚', 'learning': '📖', 'course': '🎓', 'book': '📕',
    'school': '🎓', 'education': '📚', 'reading': '📖', 'exam': '📝',
    'test': '✍️', 'homework': '📓', 'class': '🏫', 'lecture': '🎓',
    'university': '🏛️', 'college': '📚', 'degree': '🎓', 'research': '🔬',
    'science': '🔬', 'math': '🔢', 'history': '📜', 'language': '🗣️',
    'english': '🇬🇧', 'spanish': '🇪🇸', 'french': '🇫🇷', 'german': '🇩🇪',
    'chinese': '🇨🇳', 'japanese': '🇯🇵', 'korean': '🇰🇷', 'hindi': '🇮🇳',
    'write': '✍️', 'writing': '✍️', 'notes': '📝', 'journal': '📔',
    
    // Creative
    'design': '🎨', 'art': '🎨', 'music': '🎵', 'photo': '📸',
    'creative': '✨', 'painting': '🖌️', 'drawing': '✏️', 'photography': '📷',
    'video': '🎬', 'film': '🎥', 'movie': '🎬', 'animation': '🎞️',
    'podcast': '🎙️', 'youtube': '▶️', 'content': '📱', 'blog': '📝',
    'craft': '🧶', 'sewing': '🧵', 'knitting': '🧶', 'diy': '🔨',
    'guitar': '🎸', 'piano': '🎹', 'drums': '🥁', 'singing': '🎤',
    'acting': '🎭', 'theater': '🎭', 'poetry': '📜', 'novel': '📚',
    
    // Tech & Development
    'code': '💻', 'dev': '💻', 'bug': '🐛', 'app': '📱',
    'programming': '💻', 'software': '💾', 'web': '🌐', 'tech': '⚙️',
    'api': '🔌', 'database': '🗄️', 'server': '🖥️', 'cloud': '☁️',
    'mobile': '📱', 'ios': '🍎', 'android': '🤖', 'website': '🌐',
    'security': '🔒', 'hack': '👨‍💻', 'ai': '🤖', 'machine': '🤖',
    'data': '📊', 'analytics': '📈', 'startup': '🚀', 'product': '📦',
    'ux': '🎨', 'ui': '🖼️', 'frontend': '🖥️', 'backend': '⚙️',
    'devops': '🔧', 'testing': '🧪', 'deploy': '🚀', 'git': '📂',
    
    // Travel & Adventure
    'travel': '✈️', 'vacation': '🏖️', 'trip': '🗺️', 'adventure': '🧭',
    'holiday': '🌴', 'flight': '✈️', 'hotel': '🏨', 'booking': '📅',
    'beach': '🏖️', 'mountain': '⛰️', 'camping': '⛺', 'hiking': '🥾',
    'road': '🛣️', 'car': '🚗', 'drive': '🚗', 'train': '🚂',
    'cruise': '🚢', 'passport': '🛂', 'visa': '📋', 'packing': '🧳',
    'explore': '🧭', 'tour': '🗺️', 'sightseeing': '📸', 'museum': '🏛️',
    'paris': '🗼', 'london': '🇬🇧', 'tokyo': '🗼', 'newyork': '🗽',
    
    // Finance & Money
    'money': '💰', 'budget': '💵', 'investment': '📈', 'finance': '💳',
    'savings': '🏦', 'shopping': '🛍️', 'bills': '💸', 'tax': '🧾',
    'crypto': '₿', 'bitcoin': '₿', 'stocks': '📈', 'trading': '📊',
    'bank': '🏦', 'credit': '💳', 'debt': '💸', 'loan': '🏦',
    'insurance': '🛡️', 'rent': '🏠', 'mortgage': '🏡', 'expense': '💸',
    'income': '💵', 'profit': '📈', 'loss': '📉', 'wealth': '💎',
    
    // Entertainment & Fun
    'game': '🎮', 'party': '🎉', 'fun': '🎊', 'entertainment': '🎭',
    'concert': '🎤', 'festival': '🎪', 'event': '📅', 'show': '🎭',
    'netflix': '📺', 'tv': '📺', 'series': '📺', 'anime': '🎌',
    'gaming': '🎮', 'playstation': '🎮', 'xbox': '🎮', 'nintendo': '🎮',
    'chess': '♟️', 'cards': '🃏', 'puzzle': '🧩', 'trivia': '❓',
    'karaoke': '🎤', 'bowling': '🎳', 'arcade': '👾', 'casino': '🎰',
    
    // Nature & Environment
    'garden': '🌱', 'nature': '🌿', 'plant': '🪴', 'environment': '🌍',
    'outdoor': '⛰️', 'pet': '🐕', 'dog': '🐕', 'cat': '🐱',
    'bird': '🐦', 'aquarium': '🐠', 'animal': '🦁', 'zoo': '🦁',
    'flower': '🌸', 'tree': '🌳', 'forest': '🌲', 'park': '🌳',
    'weather': '🌤️', 'rain': '🌧️', 'sun': '☀️', 'snow': '❄️',
    'recycle': '♻️', 'eco': '🌱', 'green': '🌿', 'sustainable': '🌍',
    
    // Home & Chores
    'clean': '🧹', 'cleaning': '🧹', 'laundry': '🧺', 'dishes': '🍽️',
    'organize': '📦', 'declutter': '🗑️', 'repair': '🔧', 'fix': '🔧',
    'furniture': '🛋️', 'decor': '🖼️', 'renovation': '🏗️', 'moving': '📦',
    'groceries': '🛒', 'errands': '🏃', 'chores': '🧹', 'maintenance': '🔧',
    
    // Social & Communication
    'call': '📞', 'phone': '📱', 'message': '💬', 'chat': '💬',
    'social': '👥', 'network': '🌐', 'instagram': '📷', 'twitter': '🐦',
    'facebook': '👍', 'linkedin': '💼', 'tiktok': '🎵', 'snapchat': '👻',
    
    // Spiritual & Mindset
    'pray': '🙏', 'prayer': '🙏', 'church': '⛪', 'temple': '🛕',
    'spiritual': '🕉️', 'gratitude': '🙏', 'affirmation': '✨', 'manifest': '✨',
    'positive': '😊', 'motivation': '💪', 'inspire': '💡', 'dream': '💭',
    
    // Miscellaneous
    'general': '📁', 'other': '📌', 'misc': '📎', 'random': '🎲',
    'idea': '💡', 'plan': '📋', 'list': '📝', 'todo': '✅',
    'reminder': '⏰', 'important': '⭐', 'urgent': '🚨', 'priority': '🔴',
    'secret': '🔐', 'private': '🔒', 'wishlist': '🎁', 'gift': '🎁',
  };

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.project?.name ?? '');
    _selectedColor = widget.project?.color ?? Colors.blue;
    _selectedEmoji = widget.project?.emoji ?? Project.defaultEmoji;
    
    // Add listener for smart emoji suggestions (works for all projects now)
    _nameController.addListener(_onProjectNameChanged);
  }

  void _onProjectNameChanged() {
    // Don't override if user manually selected an emoji
    if (_emojiManuallyChanged) return;
    
    final suggestedEmoji = _suggestEmojiFromName(_nameController.text);
    if (suggestedEmoji != null && suggestedEmoji != _selectedEmoji) {
      setState(() {
        _selectedEmoji = suggestedEmoji;
      });
    }
  }

  String? _suggestEmojiFromName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    
    // Simple split by space - no regex needed
    final lowerName = trimmed.toLowerCase();
    final words = lowerName.split(' ').where((w) => w.isNotEmpty).toList();
    
    // Check each word against our keyword map
    for (final word in words) {
      // Remove any non-letter characters
      final cleanWord = word.replaceAll(RegExp('[^a-z]'), '');
      if (cleanWord.isEmpty) continue;
      
      // Exact match
      if (_keywordEmojiMap.containsKey(cleanWord)) {
        return _keywordEmojiMap[cleanWord];
      }
    }
    
    // Check if any keyword is contained in the full name
    for (final entry in _keywordEmojiMap.entries) {
      if (lowerName.contains(entry.key)) {
        return entry.value;
      }
    }
    
    return null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showEmojiSelector() {
    // Mark emoji as manually changed when user opens picker
    _emojiManuallyChanged = true;
    
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final searchController = TextEditingController();
        
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent, // Clean look
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28), // More rounded M3 style
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Select Icon',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
                  foregroundColor: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
          contentPadding: const EdgeInsets.all(24),
          content: SizedBox(
            width: 360, // Slightly wider
            height: 500, // Taller for better view
            child: Column(
              children: [
                // Custom Search Bar on Top
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Search emoji...',
                    hintStyle: TextStyle(
                      color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: colorScheme.primary,
                    ),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: colorScheme.primary.withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Emoji Picker
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: EmojiPicker(
                      textEditingController: searchController,
                      onEmojiSelected: (category, emoji) {
                        setState(() => _selectedEmoji = emoji.emoji);
                        Navigator.pop(context);
                      },
                      config: Config(
                        height: 400,
                        checkPlatformCompatibility: true,
                        emojiViewConfig: EmojiViewConfig(
                          columns: 8,
                          emojiSizeMax: 28,
                          verticalSpacing: 8, // Little spacing
                          horizontalSpacing: 8,
                          gridPadding: const EdgeInsets.symmetric(horizontal: 4),
                          backgroundColor: colorScheme.surface,
                          buttonMode: ButtonMode.MATERIAL,
                          recentsLimit: 28,
                        ),
                        viewOrderConfig: const ViewOrderConfig(
                          top: EmojiPickerItem.categoryBar,
                          middle: EmojiPickerItem.emojiView,
                          bottom: EmojiPickerItem.searchBar,
                        ),
                        bottomActionBarConfig: const BottomActionBarConfig(
                          enabled: false,
                        ),
                        searchViewConfig: const SearchViewConfig(
                          backgroundColor: Colors.transparent,
                          buttonIconColor: Colors.transparent,
                        ),
                        skinToneConfig: const SkinToneConfig(enabled: false),
                        categoryViewConfig: CategoryViewConfig(
                          backgroundColor: colorScheme.surface,
                          indicatorColor: colorScheme.primary,
                          iconColor: colorScheme.onSurfaceVariant,
                          iconColorSelected: colorScheme.primary,
                          tabBarHeight: 46,
                          categoryIcons: const CategoryIcons(
                            recentIcon: Icons.access_time_rounded,
                            smileyIcon: Icons.emoji_emotions_rounded,
                            animalIcon: Icons.pets_rounded,
                            foodIcon: Icons.restaurant_rounded,
                            activityIcon: Icons.sports_soccer_rounded,
                            travelIcon: Icons.flight_rounded,
                            objectIcon: Icons.lightbulb_rounded,
                            symbolIcon: Icons.tag_rounded,
                            flagIcon: Icons.flag_rounded,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _isSaving = true);

    final isNewProject = widget.project == null;

    try {
      if (widget.project != null) {
        // Update existing
        final updated = widget.project!.copyWith(
          name: name,
          color: _selectedColor,
          emoji: _selectedEmoji,
        );
        ref.read(projectListProvider.notifier).updateProject(updated);
      } else {
        // Create new
        final newProject = Project.create(
          name: name,
          color: _selectedColor,
          emoji: _selectedEmoji,
        );
        ref.read(projectListProvider.notifier).addProject(newProject);
      }

      if (mounted) {
        Navigator.of(context).pop();

        // Celebrate new project creation
        if (isNewProject) {
          ConfettiOverlay.show(context);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isNew = widget.project == null;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Close',
        ),
        title: Text(
          isNew ? 'New Project' : 'Edit Project',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Emoji Preview
              Center(
                child: GestureDetector(
                  onTap: _showEmojiSelector,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: _selectedColor.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _selectedColor.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Text(
                          _selectedEmoji,
                          style: const TextStyle(fontSize: 48),
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: colorScheme.outline),
                          ),
                          child: Icon(
                            Icons.edit,
                            size: 12,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Tap to change icon',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Name Input
              TextFormField(
                controller: _nameController,
                autofocus: isNew,
                decoration: InputDecoration(
                  labelText: 'Project Name',
                  hintText: 'Enter project name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
                ),
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Color Picker Section
              Text(
                'Color Theme',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              ColorPicker(
                selectedColor: _selectedColor,
                onColorSelected: (color) => setState(() => _selectedColor = color),
              ),
              const SizedBox(height: 40),

              // Save Button
              FilledButton(
                onPressed: _isSaving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: _selectedColor,
                  foregroundColor:
                      _selectedColor.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isNew ? 'Create Project' : 'Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
