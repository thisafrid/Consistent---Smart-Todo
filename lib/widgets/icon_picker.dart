import 'package:flutter/material.dart';

class IconPicker extends StatelessWidget {
  final IconData selectedIcon;
  final Function(IconData) onIconSelected;
  final Color selectedColor;

  const IconPicker({
    super.key,
    required this.selectedIcon,
    required this.onIconSelected,
    this.selectedColor = Colors.blue,
  });

  static const List<IconData> icons = [
    Icons.inbox,
    Icons.work,
    Icons.shopping_cart,
    Icons.favorite,
    Icons.restaurant,
    Icons.fitness_center,
    Icons.school,
    Icons.home,
    Icons.attach_money,
    Icons.flight,
    Icons.build,
    Icons.palette,
    Icons.music_note,
    Icons.sports_soccer,
    Icons.pets,
    Icons.directions_car,
    Icons.park,
    Icons.beach_access,
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 6,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: icons.length,
        itemBuilder: (context, index) {
          final icon = icons[index];
          final isSelected = icon.codePoint == selectedIcon.codePoint;

          return GestureDetector(
            onTap: () => onIconSelected(icon),
            child: Container(
              decoration: BoxDecoration(
                color: isSelected ? selectedColor.withOpacity(0.15) : Colors.grey.withOpacity(0.1),
                shape: BoxShape.circle,
                border: isSelected
                    ? Border.all(color: selectedColor, width: 2)
                    : null,
              ),
              child: Icon(
                icon,
                color: isSelected ? selectedColor : Colors.grey[600],
                size: 24,
              ),
            ),
          );
        },
      ),
    );
  }
}
