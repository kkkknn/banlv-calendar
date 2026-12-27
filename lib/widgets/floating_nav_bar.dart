import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Floating, rounded bottom tab bar in the spirit of modern iOS tab bars.
///
/// It sits in [Scaffold.bottomNavigationBar] with transparent side margins, so
/// scroll views and the quick-paint bar above it are never covered.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const List<_NavItemData> _items = <_NavItemData>[
    _NavItemData(
      id: 'calendar',
      label: '日历',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    _NavItemData(
      id: 'roster',
      label: '轮班',
      icon: Icons.event_repeat_outlined,
      selectedIcon: Icons.event_repeat_rounded,
    ),
    _NavItemData(
      id: 'stats',
      label: '统计',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
    _NavItemData(
      id: 'settings',
      label: '设置',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x29233B32),
            blurRadius: 28,
            spreadRadius: -3,
            offset: Offset(0, 11),
          ),
          BoxShadow(
            color: Color(0x0F233B32),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        key: const ValueKey<String>('floating-nav-bar'),
        color: AppColors.surface.withValues(alpha: 0.94),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(34),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.78),
            width: 1.1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 62,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Row(
              children: List<Widget>.generate(_items.length, (int index) {
                final _NavItemData item = _items[index];
                return Expanded(
                  child: _FloatingNavItem(
                    item: item,
                    selected: index == currentIndex,
                    onTap: () => onSelected(index),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _FloatingNavItem extends StatelessWidget {
  const _FloatingNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected ? AppColors.forest : AppColors.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey<String>('nav-${item.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(27),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: selected ? AppColors.sage : Colors.transparent,
              borderRadius: BorderRadius.circular(27),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 22,
                  color: foreground,
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 10.5,
                    height: 1.05,
                    letterSpacing: 0.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
