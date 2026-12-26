import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/mushaf_style.dart';

/// إطار المصحف الشريف المطابق للمصحف المطبوع الفاخر:
/// برواز مسنن ملوّن مزدان بالزخارف الإسلامية والنجوم الثمانية في الزوايا + ترويسة نظيفة خارج الإطار + رقم صفحة بالأسفل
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
    final borderColor =
        paper.isDark ? frame.dark.withValues(alpha: 0.82) : frame.primary;
    final darkAccent = paper.isDark ? frame.secondary : frame.dark;
    final headerInk = paper.isDark ? paper.textColor : const Color(0xFF141517);

    return Container(
      color: paper.background,
      child: Column(
        children: [
          // الترويسة العلوية النظيفة خارج الإطار (يمين: الجزء | يسار: أسماء السور)
          GestureDetector(
            onTap: onHeaderTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 3),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  children: [
                    Text(
                      juzTitle,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: headerInk,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        surahTitle,
                        textAlign: TextAlign.left,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: headerInk,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // البرواز الإسلامي المسنن المزخرف المحيط بكامل الصفحة (مع كاش رسومي RepaintBoundary لسلاسة التقليب)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ScallopedMushafFramePainter(
                    bandColor: borderColor,
                    accentColor: darkAccent,
                    softColor: frame.secondary,
                    paperBg: paper.background,
                    isDark: paper.isDark,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 23, 24, 23),
                    child: child,
                  ),
                ),
              ),
            ),
          ),

          // رقم الصفحة النظيف أسفل الإطار تماماً مع زخرفة جانبية ناعمة
          GestureDetector(
            onTap: onPageTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TinyDiamond(color: darkAccent.withValues(alpha: 0.55)),
                  const SizedBox(width: 8),
                  Text(
                    AppConstants.toArabicDigits(pageNumber),
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: headerInk,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _TinyDiamond(color: darkAccent.withValues(alpha: 0.55)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TinyDiamond extends StatelessWidget {
  final Color color;
  const _TinyDiamond({required this.color});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}

/// شريط عنوان السورة المزخرف بالزخارف الإسلامية:
/// اسم السورة مضبوط ومتوازن تماماً داخل الخرطوشة البيضاء بدون أي خروج فوق أو تحت
class MushafSurahBanner extends StatelessWidget {
  final String surahName;
  final String? qcf4HeaderChar;
  final String? revelationLabel;
  final int? ayahCount;
  final MushafFrameStyle frame;
  final MushafPaperStyle paper;
  final double height;

  const MushafSurahBanner({
    super.key,
    required this.surahName,
    this.qcf4HeaderChar,
    this.revelationLabel,
    this.ayahCount,
    required this.frame,
    required this.paper,
    this.height = 38,
  });

  @override
  Widget build(BuildContext context) {
    final ribbonColor =
        paper.isDark ? frame.dark.withValues(alpha: 0.90) : frame.primary;
    final darkAccent = paper.isDark ? frame.secondary : frame.dark;
    final cartoucheBg = paper.isDark ? paper.background : Colors.white;
    final inkColor = paper.isDark ? paper.textColor : const Color(0xFF0A0B0D);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _PrintedSurahRibbonPainter(
          ribbonColor: ribbonColor,
          cartoucheBg: cartoucheBg,
          accentColor: darkAccent,
          softColor: frame.secondary,
          isDark: paper.isDark,
        ),
        child: Center(
          child: Padding(
            // ضبط مساحة اسم السورة داخل الخرطوشة البيضاء بهامش مريح من جميع الجهات
            padding: EdgeInsets.symmetric(
              horizontal: 38,
              vertical: height * 0.19,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: qcf4HeaderChar != null && qcf4HeaderChar!.isNotEmpty
                  ? Text(
                      qcf4HeaderChar!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'QCF4_QBSML',
                        // تصغير متوازن حتى لا تتجاوز الحروف والتشكيل حدود الشريط أبداً
                        fontSize: height * 0.54,
                        color: inkColor,
                        height: 1.0,
                      ),
                    )
                  : Text(
                      surahName,
                      style: TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: height * 0.42,
                        color: inkColor,
                        height: 1.1,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// وسم رقم الآية الزخرفي الممتلئ (نجمة إسلامية عشرية ناعمة بحد داخلي دقيق ورقم واضح)
class MushafAyahRosette extends StatelessWidget {
  final int ayahNumber;
  final Color fillColor;
  final Color textColor;
  final Color? ringColor;
  final double size;

  const MushafAyahRosette({
    super.key,
    required this.ayahNumber,
    required this.fillColor,
    required this.textColor,
    this.ringColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.08,
      child: CustomPaint(
        painter: _ScallopedRosettePainter(
          fillColor: fillColor,
          ringColor: ringColor ?? textColor.withValues(alpha: 0.28),
        ),
        child: Center(
          child: Text(
            AppConstants.toArabicDigits(ayahNumber),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: size * (ayahNumber >= 100 ? 0.35 : 0.46),
              fontWeight: FontWeight.w800,
              color: textColor,
              height: 1.0,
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
      height: 204,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: MushafOrnateFrame(
          frame: frame,
          paper: paper,
          juzTitle: 'الجزء الثلاثون',
          surahTitle: 'سورة الإخلاص',
          pageNumber: 604,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MushafSurahBanner(
                surahName: 'سُورَةُ الإِخْلَاصِ',
                frame: frame,
                paper: paper,
                height: 34,
              ),
              const SizedBox(height: 6),
              Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                style: TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 13.5,
                  color: paper.textColor,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 5),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    Text(
                      'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
                      style: TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: 15,
                        color: paper.textColor,
                      ),
                    ),
                    MushafAyahRosette(
                      ayahNumber: 1,
                      fillColor: paper.isDark
                          ? frame.dark.withValues(alpha: 0.9)
                          : frame.badgeBg,
                      textColor: paper.isDark
                          ? paper.textColor
                          : const Color(0xFF0E1012),
                      ringColor: frame.dark.withValues(alpha: 0.45),
                      size: 19,
                    ),
                    Text(
                      'ٱللَّهُ ٱلصَّمَدُ',
                      style: TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: 15,
                        color: paper.textColor,
                      ),
                    ),
                    MushafAyahRosette(
                      ayahNumber: 2,
                      fillColor: paper.isDark
                          ? frame.dark.withValues(alpha: 0.9)
                          : frame.badgeBg,
                      textColor: paper.isDark
                          ? paper.textColor
                          : const Color(0xFF0E1012),
                      ringColor: frame.dark.withValues(alpha: 0.45),
                      size: 19,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// رسّام البرواز الإسلامي المسنن المزخرف بنقوش الألماس والنجوم الثمانية في الزوايا
class _ScallopedMushafFramePainter extends CustomPainter {
  final Color bandColor;
  final Color accentColor;
  final Color softColor;
  final Color paperBg;
  final bool isDark;

  _ScallopedMushafFramePainter({
    required this.bandColor,
    required this.accentColor,
    required this.softColor,
    required this.paperBg,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const outerInset = 4.0;
    const bandWidth = 15.5;
    const toothDepth = 3.5;
    const toothStep = 14.0;

    final path = Path();
    final left = outerInset;
    final top = outerInset;
    final right = size.width - outerInset;
    final bottom = size.height - outerInset;

    // الحافة الخارجية المسننة بنقوش متناظرة
    path.moveTo(left, top);
    for (double x = left; x < right; x += toothStep) {
      final mid = (x + toothStep / 2).clamp(left, right);
      final end = (x + toothStep).clamp(left, right);
      path.lineTo(mid, top - toothDepth);
      path.lineTo(end, top);
    }
    for (double y = top; y < bottom; y += toothStep) {
      final mid = (y + toothStep / 2).clamp(top, bottom);
      final end = (y + toothStep).clamp(top, bottom);
      path.lineTo(right + toothDepth, mid);
      path.lineTo(right, end);
    }
    for (double x = right; x > left; x -= toothStep) {
      final mid = (x - toothStep / 2).clamp(left, right);
      final end = (x - toothStep).clamp(left, right);
      path.lineTo(mid, bottom + toothDepth);
      path.lineTo(end, bottom);
    }
    for (double y = bottom; y > top; y -= toothStep) {
      final mid = (y - toothStep / 2).clamp(top, bottom);
      final end = (y - toothStep).clamp(top, bottom);
      path.lineTo(left - toothDepth, mid);
      path.lineTo(left, end);
    }
    path.close();

    // تعبئة البرواز الخارجي
    canvas.drawPath(path, Paint()..color = bandColor);

    // المستطيل الداخلي النقي للقراءة
    final innerRect = Rect.fromLTRB(
      left + bandWidth,
      top + bandWidth,
      right - bandWidth,
      bottom - bandWidth,
    );
    canvas.drawRect(innerRect, Paint()..color = paperBg);

    // نقش إسلامي متكرر داخل شريط البرواز (معينات متصلة ونقاط مضيئة)
    final latticeColor = isDark
        ? softColor.withValues(alpha: 0.42)
        : Colors.white.withValues(alpha: 0.58);
    final latticeDot = isDark
        ? softColor.withValues(alpha: 0.65)
        : accentColor.withValues(alpha: 0.42);
    final lp = Paint()
      ..color = latticeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    final dp = Paint()..color = latticeDot;

    const step = 16.0;
    final topCy = top + bandWidth / 2;
    final botCy = bottom - bandWidth / 2;
    for (double x = left + bandWidth + 8; x < right - bandWidth - 4; x += step) {
      _drawMiniDiamond(canvas, Offset(x, topCy), 4.2, lp, dp);
      _drawMiniDiamond(canvas, Offset(x, botCy), 4.2, lp, dp);
    }
    final leftCx = left + bandWidth / 2;
    final rightCx = right - bandWidth / 2;
    for (double y = top + bandWidth + 8; y < bottom - bandWidth - 4; y += step) {
      _drawMiniDiamond(canvas, Offset(leftCx, y), 4.2, lp, dp);
      _drawMiniDiamond(canvas, Offset(rightCx, y), 4.2, lp, dp);
    }

    // نجوم ثمانية إسلامية في الزوايا الأربع
    final cornerOuter = Paint()..color = paperBg;
    final cornerFill = Paint()..color = accentColor.withValues(alpha: 0.78);
    final cornerCenter = Paint()..color = isDark ? paperBg : Colors.white;
    for (final c in [
      Offset(leftCx, topCy),
      Offset(rightCx, topCy),
      Offset(leftCx, botCy),
      Offset(rightCx, botCy),
    ]) {
      _drawEightPointStar(canvas, c, 6.8, 3.6, cornerOuter);
      _drawEightPointStar(canvas, c, 5.4, 2.7, cornerFill);
      canvas.drawCircle(c, 1.5, cornerCenter);
    }

    // خطان داخليان دقيقان لإبراز حدود صفحة المصحف
    canvas.drawRect(
      innerRect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawRect(
      innerRect.deflate(2.5),
      Paint()
        ..color = bandColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );
  }

  void _drawMiniDiamond(
      Canvas canvas, Offset c, double r, Paint stroke, Paint dot) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.95, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.95, c.dy)
      ..close();
    canvas.drawPath(p, stroke);
    canvas.drawCircle(c, 1.35, dot);
  }

  void _drawEightPointStar(
      Canvas canvas, Offset c, double rOut, double rIn, Paint paint) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      final r = i.isEven ? rOut : rIn;
      final px = c.dx + r * math.cos(a);
      final py = c.dy + r * math.sin(a);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScallopedMushafFramePainter oldDelegate) =>
      oldDelegate.bandColor != bandColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.paperBg != paperBg ||
      oldDelegate.isDark != isDark;
}

/// رسّام شريط السورة المزخرف بالنجوم الإسلامية الثمانية وخطوط الزخرفة على الجانبين
class _PrintedSurahRibbonPainter extends CustomPainter {
  final Color ribbonColor;
  final Color cartoucheBg;
  final Color accentColor;
  final Color softColor;
  final bool isDark;

  _PrintedSurahRibbonPainter({
    required this.ribbonColor,
    required this.cartoucheBg,
    required this.accentColor,
    required this.softColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final vPad = size.height * 0.12;
    final ribbonRect = Rect.fromLTRB(0, vPad, size.width, size.height - vPad);
    final rrect = RRect.fromRectAndRadius(ribbonRect, const Radius.circular(4));

    canvas.drawRRect(rrect, Paint()..color = ribbonColor);

    // إطار رفيع حول شريط السورة
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // خطان زخرفيان أعلى وأسفل الشريط
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.25 : 0.62)
      ..strokeWidth = 0.9;
    canvas.drawLine(
      Offset(4, ribbonRect.top + 2.6),
      Offset(size.width - 4, ribbonRect.top + 2.6),
      linePaint,
    );
    canvas.drawLine(
      Offset(4, ribbonRect.bottom - 2.6),
      Offset(size.width - 4, ribbonRect.bottom - 2.6),
      linePaint,
    );

    // زخارف إسلامية (نجوم ثمانية ومعينات) على يمين ويسار الخرطوشة
    final cx = size.width / 2;
    final cy = size.height / 2;
    final halfW = (size.width * 0.24).clamp(64.0, 96.0);
    final starPaint = Paint()
      ..color = isDark
          ? softColor.withValues(alpha: 0.50)
          : Colors.white.withValues(alpha: 0.62);
    final dotPaint = Paint()..color = accentColor.withValues(alpha: 0.48);

    for (double x = 14; x < size.width - 10; x += 17) {
      if ((x - cx).abs() < halfW + 18) continue;
      final path = Path();
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        final r = i.isEven ? 6.0 : 2.8;
        final px = x + r * math.cos(a);
        final py = cy + r * math.sin(a);
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      canvas.drawPath(path, starPaint);
      canvas.drawCircle(Offset(x, cy), 1.6, dotPaint);
    }

    // الخرطوشة البيضاء المزخرفة في المنتصف (أقواس متماثلة + أطراف مدبّبة)
    final halfH = size.height * 0.44;
    final tipW = halfW + 18;
    final cartouche = Path()
      ..moveTo(cx - tipW, cy)
      ..quadraticBezierTo(cx - halfW - 5, cy - halfH * 0.26, cx - halfW + 8,
          cy - halfH * 0.72)
      ..quadraticBezierTo(cx - halfW + 18, cy - halfH, cx, cy - halfH)
      ..quadraticBezierTo(cx + halfW - 18, cy - halfH, cx + halfW - 8,
          cy - halfH * 0.72)
      ..quadraticBezierTo(
          cx + halfW + 5, cy - halfH * 0.26, cx + tipW, cy)
      ..quadraticBezierTo(cx + halfW + 5, cy + halfH * 0.26, cx + halfW - 8,
          cy + halfH * 0.72)
      ..quadraticBezierTo(cx + halfW - 18, cy + halfH, cx, cy + halfH)
      ..quadraticBezierTo(cx - halfW + 18, cy + halfH, cx - halfW + 8,
          cy + halfH * 0.72)
      ..quadraticBezierTo(
          cx - halfW - 5, cy + halfH * 0.26, cx - tipW, cy)
      ..close();

    canvas.drawPath(cartouche, Paint()..color = cartoucheBg);
    canvas.drawPath(
      cartouche,
      Paint()
        ..color = accentColor.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // نقطتا زخرفة جانبيتان دقيقتان على طرفي الخرطوشة
    canvas.drawCircle(Offset(cx - tipW + 7, cy), 1.8, dotPaint);
    canvas.drawCircle(Offset(cx + tipW - 7, cy), 1.8, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _PrintedSurahRibbonPainter oldDelegate) =>
      oldDelegate.ribbonColor != ribbonColor ||
      oldDelegate.cartoucheBg != cartoucheBg ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isDark != isDark;
}

/// رسّام وردة الآية الممتلئة (10 فصوص متماثلة مع إطار رقيق أنيق)
class _ScallopedRosettePainter extends CustomPainter {
  final Color fillColor;
  final Color ringColor;

  _ScallopedRosettePainter({
    required this.fillColor,
    required this.ringColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = size.width * 0.48;
    final ry = size.height * 0.46;
    const lobes = 10;

    final path = Path();
    for (var i = 0; i <= 60; i++) {
      final a = (i / 60) * 2 * math.pi;
      final wave = 0.89 + 0.11 * math.cos(lobes * a);
      final px = cx + rx * wave * math.cos(a);
      final py = cy + ry * wave * math.sin(a);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65,
    );
  }

  @override
  bool shouldRepaint(covariant _ScallopedRosettePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.ringColor != ringColor;
}
