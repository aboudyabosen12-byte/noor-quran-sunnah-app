import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/mushaf_style.dart';

/// إطار المصحف الشريف الفاخر المطابق للمصاحف المطبوعة المذهّبة:
/// برواز متدرج مزخرف بجديلة هندسية إسلامية + شمسات زوايا متعددة الطبقات + تيجان منتصف + ترويسة ورقم صفحة
class MushafOrnateFrame extends StatelessWidget {
  final Widget child;
  final MushafFrameStyle frame;
  final MushafPaperStyle paper;
  final String juzTitle;
  final String surahTitle;
  final int pageNumber;
  final String? sideLabel;
  final bool shrinkWrapContent;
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
    this.shrinkWrapContent = false,
    this.onPageTap,
    this.onHeaderTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        paper.isDark ? frame.dark.withValues(alpha: 0.92) : frame.primary;
    final darkAccent = paper.isDark ? frame.secondary : frame.dark;
    final goldTrim =
        paper.isDark ? frame.goldTrim.withValues(alpha: 0.85) : frame.goldTrim;
    final headerInk = paper.isDark ? paper.textColor : const Color(0xFF161513);

    final frameBody = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ScallopedMushafFramePainter(
            bandColor: borderColor,
            accentColor: darkAccent,
            softColor: frame.secondary,
            goldColor: goldTrim,
            paperBg: paper.background,
            isDark: paper.isDark,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: child,
          ),
        ),
      ),
    );

    return Container(
      color: paper.background,
      child: Column(
        mainAxisSize: shrinkWrapContent ? MainAxisSize.min : MainAxisSize.max,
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
                    _TinyGoldStar(color: goldTrim),
                    const SizedBox(width: 5),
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
                    const SizedBox(width: 5),
                    _TinyGoldStar(color: goldTrim),
                  ],
                ),
              ),
            ),
          ),

          // البرواز الإسلامي المسنن المذهّب (كاش رسومي RepaintBoundary لسلاسة فائقة)
          if (shrinkWrapContent) frameBody else Expanded(child: frameBody),

          // رقم الصفحة النظيف أسفل الإطار مع حلية مذهبة متناظرة
          GestureDetector(
            onTap: onPageTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 18,
                    height: 0.9,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          goldTrim.withValues(alpha: 0.0),
                          goldTrim.withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  _TinyDiamond(color: goldTrim),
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
                  _TinyDiamond(color: goldTrim),
                  const SizedBox(width: 5),
                  Container(
                    width: 18,
                    height: 0.9,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          goldTrim.withValues(alpha: 0.78),
                          goldTrim.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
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

class _TinyGoldStar extends StatelessWidget {
  final Color color;
  const _TinyGoldStar({required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(9, 9),
      painter: _MiniStarPainter(color: color),
    );
  }
}

class _MiniStarPainter extends CustomPainter {
  final Color color;
  const _MiniStarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final rOut = size.width * 0.48;
    final rIn = size.width * 0.22;
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final r = i.isEven ? rOut : rIn;
      final x = c.dx + r * math.cos(a);
      final y = c.dy + r * math.sin(a);
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MiniStarPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// شريط عنوان السورة المزخرف بالتذهيب الإسلامي الواقعي:
/// اسم السورة مضبوط ومتوازن تماماً داخل الخرطوشة المذهبة بدون أي خروج فوق أو تحت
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
        paper.isDark ? frame.dark.withValues(alpha: 0.94) : frame.primary;
    final darkAccent = paper.isDark ? frame.secondary : frame.dark;
    final cartoucheBg =
        paper.isDark ? paper.background : const Color(0xFFFFFDF8);
    final goldTrim =
        paper.isDark ? frame.goldTrim.withValues(alpha: 0.88) : frame.goldTrim;
    final inkColor = paper.isDark ? paper.textColor : const Color(0xFF0B0A08);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _PrintedSurahRibbonPainter(
          ribbonColor: ribbonColor,
          cartoucheBg: cartoucheBg,
          accentColor: darkAccent,
          softColor: frame.secondary,
          goldColor: goldTrim,
          isDark: paper.isDark,
        ),
        child: Center(
          child: Padding(
            // ضبط مساحة اسم السورة داخل الخرطوشة بهامش مريح من جميع الجهات
            padding: EdgeInsets.symmetric(
              horizontal: 42,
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

/// وسم رقم الآية الزخرفي الممتلئ (وردة عشرية إسلامية بحد مذهب مزدوج وإضاءة دافئة)
class MushafAyahRosette extends StatelessWidget {
  final int ayahNumber;
  final Color fillColor;
  final Color textColor;
  final Color? ringColor;
  final Color? goldColor;
  final double size;

  const MushafAyahRosette({
    super.key,
    required this.ayahNumber,
    required this.fillColor,
    required this.textColor,
    this.ringColor,
    this.goldColor,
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
          ringColor: ringColor ?? textColor.withValues(alpha: 0.34),
          goldColor: goldColor ?? const Color(0xFFC59B43),
        ),
        child: Center(
          child: Text(
            AppConstants.toArabicDigits(ayahNumber),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: size * (ayahNumber >= 100 ? 0.34 : 0.45),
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
      height: 208,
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
                      ringColor: frame.dark.withValues(alpha: 0.50),
                      goldColor: frame.goldTrim,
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
                      ringColor: frame.dark.withValues(alpha: 0.50),
                      goldColor: frame.goldTrim,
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

/// رسّام البرواز الإسلامي المذهّب:
/// تدرج لوني عميق، جديلة معينات ونجوم ثمانية متصلة، شمسات زوايا متعددة الطبقات، وتيجان منتصف رقيقة
class _ScallopedMushafFramePainter extends CustomPainter {
  final Color bandColor;
  final Color accentColor;
  final Color softColor;
  final Color goldColor;
  final Color paperBg;
  final bool isDark;

  _ScallopedMushafFramePainter({
    required this.bandColor,
    required this.accentColor,
    required this.softColor,
    required this.goldColor,
    required this.paperBg,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const outerInset = 4.5;
    const bandWidth = 15.8;
    const toothDepth = 3.2;
    const toothStep = 13.0;

    final left = outerInset;
    final top = outerInset;
    final right = size.width - outerInset;
    final bottom = size.height - outerInset;

    final outerPath = Path()..moveTo(left, top);
    for (double x = left; x < right; x += toothStep) {
      final mid = (x + toothStep / 2).clamp(left, right);
      final end = (x + toothStep).clamp(left, right);
      outerPath.lineTo(mid, top - toothDepth);
      outerPath.lineTo(end, top);
    }
    for (double y = top; y < bottom; y += toothStep) {
      final mid = (y + toothStep / 2).clamp(top, bottom);
      final end = (y + toothStep).clamp(top, bottom);
      outerPath.lineTo(right + toothDepth, mid);
      outerPath.lineTo(right, end);
    }
    for (double x = right; x > left; x -= toothStep) {
      final mid = (x - toothStep / 2).clamp(left, right);
      final end = (x - toothStep).clamp(left, right);
      outerPath.lineTo(mid, bottom + toothDepth);
      outerPath.lineTo(end, bottom);
    }
    for (double y = bottom; y > top; y -= toothStep) {
      final mid = (y - toothStep / 2).clamp(top, bottom);
      final end = (y - toothStep).clamp(top, bottom);
      outerPath.lineTo(left - toothDepth, mid);
      outerPath.lineTo(left, end);
    }
    outerPath.close();

    // تعبئة البرواز بتدرج معدني ناعم يعطي عمقاً واقعياً
    final outerBounds = Rect.fromLTRB(
      left - toothDepth,
      top - toothDepth,
      right + toothDepth,
      bottom + toothDepth,
    );
    final bandPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: isDark
            ? [
                bandColor,
                Color.lerp(bandColor, Colors.black, 0.28)!,
                bandColor,
              ]
            : [
                Color.lerp(bandColor, softColor, 0.25)!,
                bandColor,
                Color.lerp(bandColor, accentColor, 0.20)!,
              ],
      ).createShader(outerBounds);
    canvas.drawPath(outerPath, bandPaint);

    // حافة خارجية مذهبة رقيقة
    canvas.drawPath(
      outerPath,
      Paint()
        ..color = goldColor.withValues(alpha: isDark ? 0.52 : 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    // المستطيل الداخلي النقي للقراءة
    final innerRect = Rect.fromLTRB(
      left + bandWidth,
      top + bandWidth,
      right - bandWidth,
      bottom - bandWidth,
    );
    canvas.drawRect(innerRect, Paint()..color = paperBg);

    // خيط مذهب فاصل في منتصف الشريط على كامل المحيط
    final midTrack = innerRect.inflate(bandWidth * 0.5);
    canvas.drawRect(
      midTrack,
      Paint()
        ..color = goldColor.withValues(alpha: isDark ? 0.35 : 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );

    // نقش هندسي إسلامي متكرر داخل شريط البرواز (معينات متصلة + نجوم دقيقة مذهبة)
    final latticeColor = isDark
        ? softColor.withValues(alpha: 0.45)
        : Colors.white.withValues(alpha: 0.68);
    final latticeDot = goldColor.withValues(alpha: isDark ? 0.75 : 0.88);
    final lp = Paint()
      ..color = latticeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    final dp = Paint()..color = latticeDot;
    final accentDot = Paint()
      ..color = (isDark ? paperBg : accentColor).withValues(alpha: 0.55);

    const step = 15.0;
    final topCy = top + bandWidth / 2;
    final botCy = bottom - bandWidth / 2;
    for (double x = left + bandWidth + 9; x < right - bandWidth - 6; x += step) {
      _drawGuillocheUnit(canvas, Offset(x, topCy), 4.6, lp, dp, accentDot);
      _drawGuillocheUnit(canvas, Offset(x, botCy), 4.6, lp, dp, accentDot);
    }
    final leftCx = left + bandWidth / 2;
    final rightCx = right - bandWidth / 2;
    for (double y = top + bandWidth + 9; y < bottom - bandWidth - 6; y += step) {
      _drawGuillocheUnit(canvas, Offset(leftCx, y), 4.6, lp, dp, accentDot);
      _drawGuillocheUnit(canvas, Offset(rightCx, y), 4.6, lp, dp, accentDot);
    }

    // شمسات زوايا متعددة الطبقات (أبيض عاجي + ذهب + لون غامق + نواة مضيئة)
    final cornerOuter = Paint()..color = isDark ? paperBg : const Color(0xFFFFFDF8);
    final cornerGold = Paint()..color = goldColor;
    final cornerFill = Paint()..color = accentColor.withValues(alpha: 0.92);
    final cornerCore = Paint()..color = isDark ? paperBg : const Color(0xFFFFF8E8);
    for (final c in [
      Offset(leftCx, topCy),
      Offset(rightCx, topCy),
      Offset(leftCx, botCy),
      Offset(rightCx, botCy),
    ]) {
      _drawEightPointStar(canvas, c, 7.8, 4.3, cornerGold);
      _drawEightPointStar(canvas, c, 6.7, 3.6, cornerOuter);
      _drawEightPointStar(canvas, c, 5.2, 2.7, cornerFill);
      canvas.drawCircle(c, 1.8, cornerGold);
      canvas.drawCircle(c, 0.9, cornerCore);
    }

    // تيجان مذهبة صغيرة على منتصف الحواف العلوية والسفلية
    _drawCenterFinial(canvas, Offset(size.width / 2, topCy), goldColor,
        cornerOuter.color, accentColor);
    _drawCenterFinial(canvas, Offset(size.width / 2, botCy), goldColor,
        cornerOuter.color, accentColor);

    // خطوط حدود داخلية مزدوجة دقيقة ومذهّبة لإبراز صفحة المصحف
    canvas.drawRect(
      innerRect,
      Paint()
        ..color = goldColor.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15,
    );
    canvas.drawRect(
      innerRect.deflate(2.3),
      Paint()
        ..color = accentColor.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
    canvas.drawRect(
      innerRect.deflate(4.0),
      Paint()
        ..color = goldColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );
  }

  void _drawGuillocheUnit(Canvas canvas, Offset c, double r, Paint stroke,
      Paint goldDot, Paint innerDot) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.96, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.96, c.dy)
      ..close();
    canvas.drawPath(p, stroke);
    canvas.drawCircle(c, 1.85, goldDot);
    canvas.drawCircle(c, 0.85, innerDot);
  }

  void _drawCenterFinial(Canvas canvas, Offset c, Color gold, Color ivory,
      Color accent) {
    final p = Path()
      ..moveTo(c.dx - 16, c.dy)
      ..quadraticBezierTo(c.dx - 8, c.dy - 6.5, c.dx, c.dy - 6.8)
      ..quadraticBezierTo(c.dx + 8, c.dy - 6.5, c.dx + 16, c.dy)
      ..quadraticBezierTo(c.dx + 8, c.dy + 6.5, c.dx, c.dy + 6.8)
      ..quadraticBezierTo(c.dx - 8, c.dy + 6.5, c.dx - 16, c.dy)
      ..close();
    canvas.drawPath(p, Paint()..color = gold);
    final inner = Path()
      ..moveTo(c.dx - 12.5, c.dy)
      ..quadraticBezierTo(c.dx - 6.5, c.dy - 4.7, c.dx, c.dy - 4.9)
      ..quadraticBezierTo(c.dx + 6.5, c.dy - 4.7, c.dx + 12.5, c.dy)
      ..quadraticBezierTo(c.dx + 6.5, c.dy + 4.7, c.dx, c.dy + 4.9)
      ..quadraticBezierTo(c.dx - 6.5, c.dy + 4.7, c.dx - 12.5, c.dy)
      ..close();
    canvas.drawPath(inner, Paint()..color = ivory);
    _drawEightPointStar(canvas, c, 3.6, 1.9, Paint()..color = accent);
    canvas.drawCircle(c, 1.0, Paint()..color = gold);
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
      oldDelegate.softColor != softColor ||
      oldDelegate.goldColor != goldColor ||
      oldDelegate.paperBg != paperBg ||
      oldDelegate.isDark != isDark;
}

/// رسّام شريط السورة المذهّب المزخرف بالشميسات الإسلامية والخطوط المعدنية على الجانبين
class _PrintedSurahRibbonPainter extends CustomPainter {
  final Color ribbonColor;
  final Color cartoucheBg;
  final Color accentColor;
  final Color softColor;
  final Color goldColor;
  final bool isDark;

  _PrintedSurahRibbonPainter({
    required this.ribbonColor,
    required this.cartoucheBg,
    required this.accentColor,
    required this.softColor,
    required this.goldColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final vPad = size.height * 0.11;
    final ribbonRect = Rect.fromLTRB(0, vPad, size.width, size.height - vPad);
    final rrect = RRect.fromRectAndRadius(ribbonRect, const Radius.circular(4));

    // تدرج لوني غني للشريط الزخرفي
    final ribbonPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                ribbonColor,
                Color.lerp(ribbonColor, Colors.black, 0.28)!,
                ribbonColor,
              ]
            : [
                Color.lerp(ribbonColor, softColor, 0.28)!,
                ribbonColor,
                Color.lerp(ribbonColor, accentColor, 0.22)!,
              ],
      ).createShader(ribbonRect);
    canvas.drawRRect(rrect, ribbonPaint);

    // إطار خارجي مذهب مزدوج
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = goldColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05,
    );
    canvas.drawRRect(
      rrect.deflate(2.2),
      Paint()
        ..color = Colors.white.withValues(alpha: isDark ? 0.24 : 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75,
    );

    // زخارف إسلامية (نجوم ثمانية مذهّبة + لآلئ عاجية) على يمين ويسار الخرطوشة
    final cx = size.width / 2;
    final cy = size.height / 2;
    final halfW = (size.width * 0.24).clamp(64.0, 98.0);
    final starPaint = Paint()
      ..color = isDark
          ? softColor.withValues(alpha: 0.45)
          : Colors.white.withValues(alpha: 0.72);
    final goldDot = Paint()..color = goldColor.withValues(alpha: 0.90);
    final accentDot = Paint()..color = accentColor.withValues(alpha: 0.62);

    for (double x = 15; x < size.width - 12; x += 16) {
      if ((x - cx).abs() < halfW + 20) continue;
      final path = Path();
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        final r = i.isEven ? 6.2 : 2.9;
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
      canvas.drawCircle(Offset(x, cy), 2.1, goldDot);
      canvas.drawCircle(Offset(x, cy), 1.0, accentDot);
    }

    // الخرطوشة العاجية المزخرفة في المنتصف بإطار مذهب مزدوج وأطراف مدبّبة
    final halfH = size.height * 0.44;
    final tipW = halfW + 19;
    final cartouche = _buildCartouchePath(cx, cy, halfW, halfH, tipW);

    // هالة ذهبية خفيفة خلف الخرطوشة
    canvas.drawPath(
      _buildCartouchePath(cx, cy, halfW + 1.4, halfH + 1.4, tipW + 2.2),
      Paint()..color = goldColor.withValues(alpha: 0.85),
    );
    canvas.drawPath(cartouche, Paint()..color = cartoucheBg);
    canvas.drawPath(
      cartouche,
      Paint()
        ..color = accentColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );
    canvas.drawPath(
      _buildCartouchePath(cx, cy, halfW - 3.5, halfH - 2.6, tipW - 4.0),
      Paint()
        ..color = goldColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );

    // فصّان مذهّبان على طرفي الخرطوشة
    for (final sideX in [cx - tipW + 7.5, cx + tipW - 7.5]) {
      canvas.drawCircle(Offset(sideX, cy), 2.4, goldDot);
      canvas.drawCircle(Offset(sideX, cy), 1.1, Paint()..color = cartoucheBg);
    }
  }

  Path _buildCartouchePath(
      double cx, double cy, double halfW, double halfH, double tipW) {
    return Path()
      ..moveTo(cx - tipW, cy)
      ..quadraticBezierTo(cx - halfW - 5, cy - halfH * 0.28, cx - halfW + 8,
          cy - halfH * 0.74)
      ..quadraticBezierTo(cx - halfW + 18, cy - halfH, cx, cy - halfH)
      ..quadraticBezierTo(cx + halfW - 18, cy - halfH, cx + halfW - 8,
          cy - halfH * 0.74)
      ..quadraticBezierTo(
          cx + halfW + 5, cy - halfH * 0.28, cx + tipW, cy)
      ..quadraticBezierTo(cx + halfW + 5, cy + halfH * 0.28, cx + halfW - 8,
          cy + halfH * 0.74)
      ..quadraticBezierTo(cx + halfW - 18, cy + halfH, cx, cy + halfH)
      ..quadraticBezierTo(cx - halfW + 18, cy + halfH, cx - halfW + 8,
          cy + halfH * 0.74)
      ..quadraticBezierTo(
          cx - halfW - 5, cy + halfH * 0.28, cx - tipW, cy)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _PrintedSurahRibbonPainter oldDelegate) =>
      oldDelegate.ribbonColor != ribbonColor ||
      oldDelegate.cartoucheBg != cartoucheBg ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.softColor != softColor ||
      oldDelegate.goldColor != goldColor ||
      oldDelegate.isDark != isDark;
}

/// رسّام وردة الآية الممتلئة (10 فصوص متماثلة بحد مذهب مزدوج وإضاءة دافئة)
class _ScallopedRosettePainter extends CustomPainter {
  final Color fillColor;
  final Color ringColor;
  final Color goldColor;

  _ScallopedRosettePainter({
    required this.fillColor,
    required this.ringColor,
    required this.goldColor,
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

    final rect = Offset.zero & size;
    final fillPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.22, -0.25),
        radius: 0.9,
        colors: [
          Color.lerp(fillColor, Colors.white, 0.24)!,
          fillColor,
        ],
      ).createShader(rect);
    canvas.drawPath(path, fillPaint);

    // حلقة مذهّبة خارجية رفيعة + إطار داخلي أنيق
    canvas.drawPath(
      path,
      Paint()
        ..color = goldColor.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      math.min(rx, ry) * 0.72,
      Paint()
        ..color = ringColor.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.55,
    );
  }

  @override
  bool shouldRepaint(covariant _ScallopedRosettePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.goldColor != goldColor;
}
