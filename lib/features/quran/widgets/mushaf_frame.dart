import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/mushaf_style.dart';

/// إطار المصحف الشريف المطابق للمصحف المطبوع (برواز مسنن عريض ملوّن + أرضية نقية + ترويسة علوية نظيفة خارج الإطار + رقم صفحة بالأسفل)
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
        paper.isDark ? frame.dark.withValues(alpha: 0.78) : frame.primary;
    final headerInk = paper.isDark ? paper.textColor : const Color(0xFF141517);

    return Container(
      color: paper.background,
      child: Column(
        children: [
          // الترويسة العلوية النظيفة خارج الإطار (يمين: الجزء/الحزب | وسط ويسار: أسماء السور)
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
                        fontSize: 13.5,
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
                          fontSize: 13.5,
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

          // البرواز الزخرفي المسنن العريض المحيط بصفحة المصحف
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: CustomPaint(
                painter: _ScallopedMushafFramePainter(
                  bandColor: borderColor,
                  paperBg: paper.background,
                ),
                child: Padding(
                  // مسافة الإطار + الهامش الأبيض الداخلي المريح للعين
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                  child: child,
                ),
              ),
            ),
          ),

          // رقم الصفحة النظيف أسفل الإطار تماماً مثل المصحف المطبوع
          GestureDetector(
            onTap: onPageTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 3),
              child: Text(
                AppConstants.toArabicDigits(pageNumber),
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: headerInk,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط عنوان السورة المطابق للمصحف المطبوع:
/// شريط ملوّن عريض مع خرطوشة بيضاء مزخرفة في المنتصف وبداخلها اسم السورة بخط عثمان طه (QCF4_QBSML)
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
    final cartoucheBg = paper.isDark ? paper.background : Colors.white;
    final inkColor = paper.isDark ? paper.textColor : const Color(0xFF0A0B0D);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _PrintedSurahRibbonPainter(
          ribbonColor: ribbonColor,
          cartoucheBg: cartoucheBg,
          accentColor: frame.secondary,
        ),
        child: Center(
          child: qcf4HeaderChar != null && qcf4HeaderChar!.isNotEmpty
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      qcf4HeaderChar!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'QCF4_QBSML',
                        fontSize: height * 0.88,
                        color: inkColor,
                        height: 1.0,
                      ),
                    ),
                  ),
                )
              : Text(
                  surahName,
                  style: TextStyle(
                    fontFamily: 'AmiriQuran',
                    fontSize: height * 0.48,
                    color: inkColor,
                    height: 1.1,
                  ),
                ),
        ),
      ),
    );
  }
}

/// وسم رقم الآية الزخرفي الممتلئ (مطابق للمصحف السماوي والبيج تماماً)
class MushafAyahRosette extends StatelessWidget {
  final int ayahNumber;
  final Color fillColor;
  final Color textColor;
  final double size;

  const MushafAyahRosette({
    super.key,
    required this.ayahNumber,
    required this.fillColor,
    required this.textColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.1,
      child: CustomPaint(
        painter: _ScallopedRosettePainter(fillColor: fillColor),
        child: Center(
          child: Text(
            AppConstants.toArabicDigits(ayahNumber),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: size * (ayahNumber >= 100 ? 0.34 : 0.44),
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
      height: 196,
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
                height: 30,
              ),
              const SizedBox(height: 6),
              Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                style: TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 15,
                  color: paper.textColor,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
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
                        fontSize: 15.5,
                        color: paper.textColor,
                      ),
                    ),
                    MushafAyahRosette(
                      ayahNumber: 1,
                      fillColor: paper.isDark
                          ? frame.dark.withValues(alpha: 0.9)
                          : frame.badgeBg,
                      textColor:
                          paper.isDark ? paper.textColor : const Color(0xFF0E1012),
                      size: 19,
                    ),
                    Text(
                      'ٱللَّهُ ٱلصَّمَدُ',
                      style: TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: 15.5,
                        color: paper.textColor,
                      ),
                    ),
                    MushafAyahRosette(
                      ayahNumber: 2,
                      fillColor: paper.isDark
                          ? frame.dark.withValues(alpha: 0.9)
                          : frame.badgeBg,
                      textColor:
                          paper.isDark ? paper.textColor : const Color(0xFF0E1012),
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

/// رسّام البرواز المسنن العريض المطابق للصورتين المرجعيتين
class _ScallopedMushafFramePainter extends CustomPainter {
  final Color bandColor;
  final Color paperBg;

  _ScallopedMushafFramePainter({
    required this.bandColor,
    required this.paperBg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const outerInset = 4.0;
    const bandWidth = 14.0;
    const toothDepth = 3.6;
    const toothStep = 14.0;

    final path = Path();
    final left = outerInset;
    final top = outerInset;
    final right = size.width - outerInset;
    final bottom = size.height - outerInset;

    // الحافة الخارجية المسننة بنقوش متناسقة (أعلى → يمين → أسفل → يسار)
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

    // تعبئة البرواز الخارجي باللون المختار (سماوي / بيج / زمردي...)
    canvas.drawPath(path, Paint()..color = bandColor);

    // المستطيل الداخلي النقي للقراءة
    final innerRect = Rect.fromLTRB(
      left + bandWidth,
      top + bandWidth,
      right - bandWidth,
      bottom - bandWidth,
    );
    canvas.drawRect(innerRect, Paint()..color = paperBg);

    // خط فاصل رقيق وناعم حول مساحة القراءة
    canvas.drawRect(
      innerRect,
      Paint()
        ..color = bandColor.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _ScallopedMushafFramePainter oldDelegate) =>
      oldDelegate.bandColor != bandColor || oldDelegate.paperBg != paperBg;
}

/// رسّام شريط السورة المطابق للصورتين المرجعيتين:
/// شريط كامل ملوّن + خرطوشة بيضاء مدبّبة الأطراف في الوسط
class _PrintedSurahRibbonPainter extends CustomPainter {
  final Color ribbonColor;
  final Color cartoucheBg;
  final Color accentColor;

  _PrintedSurahRibbonPainter({
    required this.ribbonColor,
    required this.cartoucheBg,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final vPad = size.height * 0.14;
    final ribbonRect = Rect.fromLTRB(0, vPad, size.width, size.height - vPad);
    canvas.drawRect(ribbonRect, Paint()..color = ribbonColor);

    // خطوط تجميلية دقيقة أعلى وأسفل الشريط
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 0.9;
    canvas.drawLine(
      Offset(0, ribbonRect.top + 2.5),
      Offset(size.width, ribbonRect.top + 2.5),
      linePaint,
    );
    canvas.drawLine(
      Offset(0, ribbonRect.bottom - 2.5),
      Offset(size.width, ribbonRect.bottom - 2.5),
      linePaint,
    );

    // الخرطوشة البيضاء المزخرفة في المنتصف (أقواس متماثلة + رأس مدبب)
    final cx = size.width / 2;
    final cy = size.height / 2;
    final halfW = (size.width * 0.28).clamp(80.0, 128.0);
    final halfH = size.height * 0.44;
    final tipW = halfW + 18;

    final cartouche = Path()
      ..moveTo(cx - tipW, cy)
      ..quadraticBezierTo(cx - halfW - 6, cy - halfH * 0.25, cx - halfW + 10, cy - halfH * 0.72)
      ..quadraticBezierTo(cx - halfW + 22, cy - halfH, cx, cy - halfH)
      ..quadraticBezierTo(cx + halfW - 22, cy - halfH, cx + halfW - 10, cy - halfH * 0.72)
      ..quadraticBezierTo(cx + halfW + 6, cy - halfH * 0.25, cx + tipW, cy)
      ..quadraticBezierTo(cx + halfW + 6, cy + halfH * 0.25, cx + halfW - 10, cy + halfH * 0.72)
      ..quadraticBezierTo(cx + halfW - 22, cy + halfH, cx, cy + halfH)
      ..quadraticBezierTo(cx - halfW + 22, cy + halfH, cx - halfW + 10, cy + halfH * 0.72)
      ..quadraticBezierTo(cx - halfW - 6, cy + halfH * 0.25, cx - tipW, cy)
      ..close();

    canvas.drawPath(cartouche, Paint()..color = cartoucheBg);
  }

  @override
  bool shouldRepaint(covariant _PrintedSurahRibbonPainter oldDelegate) =>
      oldDelegate.ribbonColor != ribbonColor ||
      oldDelegate.cartoucheBg != cartoucheBg ||
      oldDelegate.accentColor != accentColor;
}

/// رسّام وردة الآية الممتلئة (8 فصوص ناعمة كما في المصحف السماوي والبيج)
class _ScallopedRosettePainter extends CustomPainter {
  final Color fillColor;

  _ScallopedRosettePainter({required this.fillColor});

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
  }

  @override
  bool shouldRepaint(covariant _ScallopedRosettePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor;
}
