import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Warm paper-to-peach wash used behind the two editor pages so they feel like
/// part of the same stationery as the calendar, not a generic settings form.
class EditorBackdrop extends StatelessWidget {
  const EditorBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment(0, 0.5),
          colors: <Color>[Color(0xFFF1E6D5), AppColors.paper, AppColors.paper],
          stops: <double>[0, 0.42, 1],
        ),
      ),
      child: child,
    );
  }
}

/// Forest-green live preview at the top of an editor. It mirrors the duty hero
/// on the calendar: warm accent dot, quiet concentric rings, strong typography.
class EditorHeroCard extends StatelessWidget {
  const EditorHeroCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.leading,
    this.tag,
    this.titleKey,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget leading;
  final String? tag;
  final Key? titleKey;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF24584C), AppColors.forestDark],
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x33203B32),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -72,
            top: -92,
            child: ExcludeSemantics(
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.07),
                    width: 22,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 18,
            top: 20,
            child: ExcludeSemantics(
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppColors.amber,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.amber,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            eyebrow,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.white.withValues(alpha: 0.82),
                              fontSize: 10.5,
                              letterSpacing: 0.65,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (tag != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: AppColors.amber.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Text(
                          tag!,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: const Color(0xFFF6D590),
                            fontSize: 10.5,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: <Widget>[
                    leading,
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            key: titleKey,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: AppColors.white,
                              fontSize: 23,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.white.withValues(alpha: 0.72),
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cream stationery card with a small tinted icon badge and clear title. Used
/// to group editor fields so the page reads as a few calm steps, not a wall.
class EditorPanel extends StatelessWidget {
  const EditorPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.caption,
    this.iconBackground = AppColors.sage,
    this.iconColor = AppColors.forest,
    this.padding = const EdgeInsets.fromLTRB(16, 15, 16, 17),
  });

  final IconData icon;
  final String title;
  final String? caption;
  final Widget child;
  final Color iconBackground;
  final Color iconColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0x14233B32)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0F243A32),
            blurRadius: 26,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18.5, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
                      ),
                    ),
                    if (caption != null) ...<Widget>[
                      const SizedBox(height: 1),
                      Text(
                        caption!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.3,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// Consistent footer for editor pages: cream bar, hairline and soft top shadow
/// so the primary save action stays anchored but still belongs to the paper UI.
class EditorSaveBar extends StatelessWidget {
  const EditorSaveBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x10233B32),
              blurRadius: 20,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

InputDecoration editorInputDecoration({
  required String hintText,
  required IconData prefixIcon,
  String? helperText,
}) {
  final OutlineInputBorder border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(17),
    borderSide: const BorderSide(color: Color(0xFFE3D7C5)),
  );
  return InputDecoration(
    hintText: hintText,
    helperText: helperText,
    helperMaxLines: 2,
    counterText: '',
    helperStyle: const TextStyle(
      fontSize: 11.3,
      height: 1.45,
      color: AppColors.inkSoft,
      fontWeight: FontWeight.w500,
    ),
    filled: true,
    fillColor: const Color(0xFFF8F2E8),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    prefixIcon: Icon(prefixIcon, size: 20, color: AppColors.inkSoft),
    prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    hintStyle: const TextStyle(
      color: AppColors.inkFaint,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    border: border,
    enabledBorder: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: const BorderSide(color: AppColors.forest, width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: const BorderSide(color: AppColors.danger),
    ),
  );
}

InputDecoration editorDropdownDecoration() {
  final OutlineInputBorder border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(17),
    borderSide: const BorderSide(color: Color(0xFFE3D7C5)),
  );
  return InputDecoration(
    filled: true,
    fillColor: const Color(0xFFF8F2E8),
    isDense: true,
    contentPadding: const EdgeInsets.fromLTRB(12, 13, 8, 13),
    border: border,
    enabledBorder: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: const BorderSide(color: AppColors.forest, width: 1.6),
    ),
  );
}
