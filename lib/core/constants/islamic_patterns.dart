import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// زخرفة هندسية إسلامية خفيفة لخلفيات البطاقات والترويسات
class IslamicPatternPainter extends CustomPainter {
  final Color color;
  final double cellSize;
  final double strokeWidth;

  IslamicPatternPainter({
    required this.color,
    this.cellSize = 54,
    this.strokeWidth = 0.85,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final cols = (size.width / cellSize).ceil() + 1;
    final rows = (size.height / cellSize).ceil() + 1;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final cx = c * cellSize + (r.isOdd ? cellSize / 2 : 0);
        final cy = r * cellSize;
        _drawEightPointStar(canvas, Offset(cx, cy), cellSize * 0.36, paint);
      }
    }
  }

  void _drawEightPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final outerAngle = i * math.pi / 4;
      final innerAngle = outerAngle + math.pi / 8;
      final ox = center.dx + radius * math.cos(outerAngle);
      final oy = center.dy + radius * math.sin(outerAngle);
      final ix = center.dx + (radius * 0.48) * math.cos(innerAngle);
      final iy = center.dy + (radius * 0.48) * math.sin(innerAngle);
      if (i == 0) {
        path.moveTo(ox, oy);
      } else {
        path.lineTo(ox, oy);
      }
      path.lineTo(ix, iy);
    }
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawCircle(center, radius * 0.22, paint);
  }

  @override
  bool shouldRepaint(covariant IslamicPatternPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.cellSize != cellSize ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// نجمة مثمنة مزخرفة لعرض رقم السورة أو الآية
class StarBadgePainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;

  StarBadgePainter({
    required this.strokeColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 1.5;

    final path = Path();
    for (var i = 0; i < 8; i++) {
      final outerAngle = i * math.pi / 4 - math.pi / 2;
      final innerAngle = outerAngle + math.pi / 8;
      final ox = center.dx + r * math.cos(outerAngle);
      final oy = center.dy + r * math.sin(outerAngle);
      final ix = center.dx + r * 0.72 * math.cos(innerAngle);
      final iy = center.dy + r * 0.72 * math.sin(innerAngle);
      if (i == 0) {
        path.moveTo(ox, oy);
      } else {
        path.lineTo(ox, oy);
      }
      path.lineTo(ix, iy);
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant StarBadgePainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.fillColor != fillColor;
}
