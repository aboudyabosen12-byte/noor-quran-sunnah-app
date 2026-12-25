import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import '../constants/islamic_patterns.dart';

/// شارة نجمة إسلامية مثمنة لعرض أرقام السور والآيات
class StarNumberBadge extends StatelessWidget {
  final int number;
  final double size;
  final Color? color;

  const StarNumberBadge({
    super.key,
    required this.number,
    this.size = 42,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final stroke = color ?? cs.secondary;
    final fill = stroke.withValues(alpha: 0.12);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: StarBadgePainter(
          strokeColor: stroke,
          fillColor: fill,
        ),
        child: Center(
          child: Text(
            AppConstants.toArabicDigits(number),
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: size * 0.32,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}
