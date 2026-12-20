import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = AppColors.surface,
    this.radius = 26,
    this.border = true,
    this.onTap,
    this.clipBehavior = Clip.none,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final bool border;
  final VoidCallback? onTap;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final Widget content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
        border: border ? Border.all(color: const Color(0x12000000)) : null,
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0A243A32),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: clipBehavior,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onTap, this.onPressed});

  final VoidCallback? onTap;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: Color(0x12000000))),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          tooltip: '返回',
          padding: EdgeInsets.zero,
          onPressed:
              onTap ?? onPressed ?? () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 22),
        ),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (leading != null) ...<Widget>[leading!, const SizedBox(width: 12)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: Theme.of(context).textTheme.headlineLarge),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.caption,
    this.trailing,
  });

  final String title;
  final String? caption;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (caption != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(caption!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class ShiftGlyph extends StatelessWidget {
  const ShiftGlyph({
    super.key,
    required this.shift,
    this.size = 42,
    this.radius,
    this.fontSize,
  });

  final ShiftType shift;
  final double size;
  final double? radius;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(shift.colorValue),
        borderRadius: BorderRadius.circular(radius ?? size * 0.32),
      ),
      child: Text(
        shift.shortLabel,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: TextStyle(
          color: shiftForeground(shift.colorValue),
          fontSize: fontSize ?? size * 0.39,
          height: 1,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 36, this.light = false});

  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BrandMarkPainter(light: light)),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.light});

  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final RRect outer = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.width * 0.32),
    );
    final Paint background =
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors:
                light
                    ? const <Color>[Color(0xFFFFF3DE), Color(0xFFF0D7B0)]
                    : const <Color>[Color(0xFFF28A60), AppColors.terra],
          ).createShader(rect);
    canvas.drawRRect(outer, background);

    final Offset center = Offset(size.width * 0.5, size.height * 0.52);
    final double r = size.width * 0.275;
    final Paint cream =
        Paint()
          ..color = light ? AppColors.forest : AppColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.082
          ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi * 0.52,
      math.pi * 1.38,
      false,
      cream,
    );
    final Paint hand =
        Paint()
          ..color = light ? AppColors.forest : AppColors.white
          ..strokeWidth = size.width * 0.075
          ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, center + Offset(0, -r * 0.64), hand);
    canvas.drawLine(center, center + Offset(r * 0.48, r * 0.18), hand);
    final Paint dot =
        Paint()..color = light ? AppColors.forest : AppColors.white;
    canvas.drawCircle(center, size.width * 0.064, dot);
    canvas.drawCircle(
      Offset(size.width * 0.76, size.height * 0.215),
      size.width * 0.048,
      dot,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) =>
      oldDelegate.light != light;
}

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 34,
    this.light = false,
    this.showTagline = false,
  });

  final double size;
  final bool light;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        BrandMark(size: size, light: light),
        SizedBox(width: size * 0.27),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '班刻',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: size * 0.6,
                  fontWeight: FontWeight.w800,
                  height: 1.12,
                  letterSpacing: 1.2,
                  color: light ? AppColors.white : AppColors.ink,
                ),
              ),
              if (showTagline)
                Text(
                  'BANKE · 把日子排成自己的节奏',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.3,
                    letterSpacing: 0.35,
                    fontWeight: FontWeight.w600,
                    color:
                        light
                            ? AppColors.white.withValues(alpha: 0.68)
                            : AppColors.inkSoft,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFD0C7B7),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}

class IconOrb extends StatelessWidget {
  const IconOrb({
    super.key,
    required this.icon,
    this.color = AppColors.sage,
    this.iconColor = AppColors.forest,
    this.size = 42,
  });

  final IconData icon;
  final Color color;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(icon, color: iconColor, size: size * 0.52),
    );
  }
}

class DotSeparator extends StatelessWidget {
  const DotSeparator({super.key, this.color = AppColors.inkFaint});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Container(
        width: 3,
        height: 3,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconOrb(
            icon: icon,
            size: 62,
            color: AppColors.sage,
            iconColor: AppColors.forest,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 7),
          Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...<Widget>[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}
