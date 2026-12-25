import 'package:material_ui/material_ui.dart';
import '../constants/islamic_patterns.dart';
import '../theme/app_theme.dart';

/// بطاقة فاخرة بتدرج زمردي وذهبي وزخرفة هندسية إسلامية خفيفة
class IslamicHeroCard extends StatelessWidget {
  final Widget child;
  final AppPalette palette;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  const IslamicHeroCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final meta = AppTheme.metaFor(palette);
    final deep = Color.lerp(meta.primary, Colors.black, 0.28)!;
    final light = Color.lerp(meta.primary, meta.accent, 0.14)!;

    final container = Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [light, meta.primary, deep],
        ),
        border: Border.all(
          color: meta.accent.withValues(alpha: 0.38),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: meta.primary.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: IslamicPatternPainter(
                  color: Colors.white.withValues(alpha: 0.07),
                  cellSize: 48,
                  strokeWidth: 0.8,
                ),
              ),
            ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return container;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        child: container,
      ),
    );
  }
}
