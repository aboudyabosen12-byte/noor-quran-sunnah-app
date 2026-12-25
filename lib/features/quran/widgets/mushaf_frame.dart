import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/mushaf_style.dart';

/// إطار المصحف الشريف المطبوع بكامل زخارفه الهندسية والنباتية
/// يدعم تغيير لون البرواز ولون أرضية الصفحة لحظياً
class MushafOrnateFrame extends StatelessWidget {
  final Widget child;
  final MushafFrameStyle frame;
  final MushafPaperStyle paper;
  final String juzTitle;
  final String surahTitle;
  final int pageNumber;
  final String? sideLabel;
  final VoidCallback? onPageTap;
  final VoidCallback? onHeaderTap;

  const MushafOrnateFrame({
    super.key,
    required this.child,
    required this.frame,
    required this.paper,
    required this.juzTitle,
    required this.surahTitle,
    required this.pageNumber,
    this.sideLabel,
    this.onPageTap,
    this.onHeaderTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderBandColor =
        paper.isDark ? frame.dark.withValues(alpha: 0.72) : frame.primary;
    final cartoucheBg =
        paper.isDark ? Color.lerp(paper.background, frame.primary, 0.18)! : Colors.white;
    final cartoucheText = paper.isDark ? paper.textColor : frame.dark;

    return Container(
      color: paper.background,
      child: Stack(
        children: [
          // البرواز الزخرفي المحيط بكامل الصفحة
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 14),
              child: CustomPaint(
                painter: _MushafBorderPainter(
                  primary: borderBandColor,
                  secondary: frame.secondary,
                  dark: paper.isDark ? frame.secondary.withValues(alpha: 0.7) : frame.dark,
                  paperBg: paper.background,
                ),
              ),
            ),
          ),

          // المحتوى الداخلي للصفحة
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 34, 24, 34),
            child: child,
          ),

          // الشريط العلوي (يمين: الجزء | يسار: اسم السورة)
          Positioned(
            top: 2,
            left: 22,
            right: 22,
            child: GestureDetector(
              onTap: onHeaderTap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _FrameCartouche(
                    text: juzTitle,
                    bg: cartoucheBg,
                    border: paper.isDark ? frame.secondary : frame.dark,
                    textColor: cartoucheText,
                  ),
                  _FrameCartouche(
                    text: surahTitle,
                    bg: cartoucheBg,
                    border: paper.isDark ? frame.secondary : frame.dark,
                    textColor: cartoucheText,
                  ),
                ],
              ),
            ),
          ),

          // وسم ربع الحزب إن وجد
          if (sideLabel != null && sideLabel!.isNotEmpty)
            Positioned(
              left: 4,
              top: 120,
              child: RotatedBox(
                quarterTurns: 3,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: cartoucheBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: paper.isDark ? frame.secondary : frame.dark,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    sideLabel!,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: cartoucheText,
                    ),
                  ),
                ),
              ),
            ),

          // الشريط السفلي (رقم الصفحة)
          Positioned(
            bottom: 2,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: onPageTap,
                child: _FrameCartouche(
                  text: AppConstants.toArabicDigits(pageNumber),
                  bg: cartoucheBg,
                  border: paper.isDark ? frame.secondary : frame.dark,
                  textColor: cartoucheText,
                  minWidth: 66,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FrameCartouche extends StatelessWidget {
  final String text;
  final Color bg;
  final Color border;
  final Color textColor;
  final double minWidth;
  final double fontSize;

  const _FrameCartouche({
    required this.text,
    required this.bg,
    required this.border,
    required this.textColor,
    this.minWidth = 88,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: minWidth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: border.withValues(alpha: 0.14),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Amiri',
          fontSize: fontSize + 1.5,
          fontWeight: FontWeight.w700,
          color: textColor,
          height: 1.25,
        ),
      ),
    );
  }
}

/// ترويسة السورة المزخرفة داخل صفحة المصحف (مطابقة للمصحف المطبوع تماماً)
class MushafSurahBanner extends StatelessWidget {
  final String surahName;
  final String revelationLabel;
  final int ayahCount;
  final MushafFrameStyle frame;
  final MushafPaperStyle paper;

  const MushafSurahBanner({
    super.key,
    required this.surahName,
    required this.revelationLabel,
    required this.ayahCount,
    required this.frame,
    required this.paper,
  });

  @override
  Widget build(BuildContext context) {
    final centerBg = paper.isDark
        ? Color.lerp(paper.background, frame.primary, 0.22)!
        : Colors.white;
    final textColor = paper.isDark ? paper.textColor : frame.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      height: 44,
      child: CustomPaint(
        painter: _SurahBannerPainter(
          primary: paper.isDark ? frame.dark.withValues(alpha: 0.85) : frame.primary,
          secondary: frame.secondary,
          dark: paper.isDark ? frame.secondary : frame.dark,
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            decoration: BoxDecoration(
              color: centerBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: paper.isDark ? frame.secondary : frame.dark,
                width: 1.1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  revelationLabel,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: paper.mutedText,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  surahName,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    height: 1.15,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${AppConstants.toArabicDigits(ayahCount)} آية',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: paper.mutedText,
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

/// معاينة حية مصغّرة لإطار وأرضية المصحف داخل الإعدادات
class MushafMiniPreview extends StatelessWidget {
  final MushafFrameStyle frame;
  final MushafPaperStyle paper;
  final String fontFamily;

  const MushafMiniPreview({
    super.key,
    required this.frame,
    required this.paper,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 178,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: MushafOrnateFrame(
          frame: frame,
          paper: paper,
          juzTitle: 'الجزء الخامس عشر',
          surahTitle: 'سورة الكهف',
          pageNumber: 293,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MushafSurahBanner(
                surahName: 'سُورَةُ الكَهْفِ',
                revelationLabel: 'مكية',
                ayahCount: 110,
                frame: frame,
                paper: paper,
              ),
              Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 17,
                  color: paper.textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'ٱلْحَمْدُ لِلَّهِ ٱلَّذِىٓ أَنزَلَ عَلَىٰ عَبْدِهِ ٱلْكِتَٰبَ ﴿١﴾',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 15,
                  color: paper.textColor,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MushafBorderPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final Color dark;
  final Color paperBg;

  _MushafBorderPainter({
    required this.primary,
    required this.secondary,
    required this.dark,
    required this.paperBg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const band = 12.0;
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final innerRect = outerRect.deflate(band);

    // شريط الإطار الخارجي الملوّن
    final bandPath = Path()
      ..addRRect(RRect.fromRectAndRadius(outerRect, const Radius.circular(6)))
      ..addRRect(RRect.fromRectAndRadius(innerRect, const Radius.circular(3)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(bandPath, Paint()..color = primary.withValues(alpha: 0.24));

    // خط خارجي مزدوج داكن
    final darkPaint = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final thinPaint = Paint()
      ..color = dark.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    canvas.drawRRect(
      RRect.fromRectAndRadius(outerRect, const Radius.circular(6)),
      darkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(outerRect.deflate(2.5), const Radius.circular(5)),
      thinPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect, const Radius.circular(3)),
      darkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect.deflate(2.5), const Radius.circular(2)),
      thinPaint,
    );

    // زخرفة هندسية متكررة داخل الإطار (أفقياً ورأسياً)
    final motifFill = Paint()..color = primary.withValues(alpha: 0.85);
    final motifAccent = Paint()..color = secondary;
    final motifStroke = Paint()
      ..color = dark.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    const step = 18.0;
    // الأعلى والأسفل
    for (double x = band + 10; x < size.width - band - 6; x += step) {
      _drawDiamond(canvas, Offset(x, band / 2), 4.0, motifFill, motifAccent, motifStroke);
      _drawDiamond(
          canvas, Offset(x, size.height - band / 2), 4.0, motifFill, motifAccent, motifStroke);
    }
    // اليمين واليسار
    for (double y = band + 10; y < size.height - band - 6; y += step) {
      _drawDiamond(canvas, Offset(band / 2, y), 4.0, motifFill, motifAccent, motifStroke);
      _drawDiamond(
          canvas, Offset(size.width - band / 2, y), 4.0, motifFill, motifAccent, motifStroke);
    }

    // ورود الزوايا الأربع المزخرفة
    for (final corner in [
      const Offset(band / 2, band / 2),
      Offset(size.width - band / 2, band / 2),
      Offset(band / 2, size.height - band / 2),
      Offset(size.width - band / 2, size.height - band / 2),
    ]) {
      canvas.drawCircle(corner, 6.2, Paint()..color = paperBg);
      canvas.drawCircle(corner, 5.4, motifFill);
      canvas.drawCircle(corner, 2.5, motifAccent);
      canvas.drawCircle(corner, 5.4, motifStroke);
    }
  }

  void _drawDiamond(
    Canvas canvas,
    Offset center,
    double r,
    Paint fill,
    Paint accent,
    Paint stroke,
  ) {
    final p = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r * 0.9, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r * 0.9, center.dy)
      ..close();
    canvas.drawPath(p, fill);
    canvas.drawPath(p, stroke);
    canvas.drawCircle(center, r * 0.32, accent);
  }

  @override
  bool shouldRepaint(covariant _MushafBorderPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.dark != dark ||
      oldDelegate.paperBg != paperBg;
}

class _SurahBannerPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final Color dark;

  _SurahBannerPainter({
    required this.primary,
    required this.secondary,
    required this.dark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 4, size.width, size.height - 8);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    // خلفية الشريط
    canvas.drawRRect(rrect, Paint()..color = primary.withValues(alpha: 0.24));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(2.5), const Radius.circular(6)),
      Paint()
        ..color = primary.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // زخارف نجمية على الجانبين
    final starFill = Paint()..color = primary.withValues(alpha: 0.85);
    final accent = Paint()..color = secondary;
    final cy = size.height / 2;

    for (double x = 14; x < size.width - 10; x += 18) {
      final distFromCenter = (x - size.width / 2).abs();
      if (distFromCenter < 76) continue;
      final path = Path();
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        final rr = i.isEven ? 6.5 : 3.2;
        final px = x + rr * math.cos(a);
        final py = cy + rr * math.sin(a);
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      canvas.drawPath(path, starFill);
      canvas.drawCircle(Offset(x, cy), 1.8, accent);
    }
  }

  @override
  bool shouldRepaint(covariant _SurahBannerPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.dark != dark;
}
