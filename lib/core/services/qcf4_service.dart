import 'dart:convert';
import 'package:flutter/services.dart';

/// نموذج كلمة/رمز داخل صفحة مصحف المدينة QCF4 (1441 هـ - خط عثمان طه)
class Qcf4Token {
  final String char;
  final String type; // w=word, e=end, s=surah_header, b=bismillah, q=quarter
  final String fontKey; // 'QB', '01'..'47'
  final String ref; // verse_key ('112:1') أو رقم السورة ('112')

  const Qcf4Token({
    required this.char,
    required this.type,
    required this.fontKey,
    required this.ref,
  });

  bool get isWord => type == 'w';
  bool get isAyahEnd => type == 'e';
  bool get isSurahHeader => type == 's';
  bool get isBismillah => type == 'b';
  bool get isQuarter => type == 'q';

  String get fontFamily =>
      fontKey == 'QB' ? 'QCF4_QBSML' : 'QCF4_Hafs_$fontKey';

  int? get surahNumber {
    if (ref.isEmpty) return null;
    if (ref.contains(':')) {
      return int.tryParse(ref.split(':').first);
    }
    return int.tryParse(ref);
  }

  int? get ayahNumber {
    if (!ref.contains(':')) return null;
    return int.tryParse(ref.split(':').last);
  }

  factory Qcf4Token.fromCompact(List<dynamic> list) => Qcf4Token(
        char: list[0] as String,
        type: list[1] as String,
        fontKey: list[2] as String,
        ref: (list.length > 3 ? list[3] : '').toString(),
      );
}

class Qcf4SurahMeta {
  final int id;
  final String nameArabic;

  const Qcf4SurahMeta({required this.id, required this.nameArabic});
}

class Qcf4Line {
  final int lineNumber;
  final List<Qcf4Token> tokens;

  const Qcf4Line({required this.lineNumber, required this.tokens});

  bool get isSurahHeaderLine =>
      tokens.length == 1 && tokens.first.isSurahHeader;
  bool get isBismillahLine => tokens.length == 1 && tokens.first.isBismillah;
}

class Qcf4Page {
  final int pageNumber;
  final String fontKey; // '01'..'47'
  final List<Qcf4SurahMeta> surahs;
  final List<Qcf4Line> lines;

  const Qcf4Page({
    required this.pageNumber,
    required this.fontKey,
    required this.surahs,
    required this.lines,
  });

  Set<String> get requiredFontKeys {
    final set = <String>{fontKey};
    for (final l in lines) {
      for (final t in l.tokens) {
        set.add(t.fontKey);
      }
    }
    return set;
  }

  factory Qcf4Page.fromJson(int pageNum, Map<String, dynamic> json) {
    final surahs = ((json['s'] as List<dynamic>?) ?? const [])
        .whereType<List<dynamic>>()
        .map((e) => Qcf4SurahMeta(id: e[0] as int, nameArabic: e[1] as String))
        .toList();

    final lines = ((json['l'] as List<dynamic>?) ?? const [])
        .whereType<List<dynamic>>()
        .map((e) {
          final ln = e[0] as int;
          final words = (e[1] as List<dynamic>)
              .whereType<List<dynamic>>()
              .map(Qcf4Token.fromCompact)
              .toList();
          return Qcf4Line(lineNumber: ln, tokens: words);
        })
        .toList();

    return Qcf4Page(
      pageNumber: pageNum,
      fontKey: json['f'] as String,
      surahs: surahs,
      lines: lines,
    );
  }
}

/// محمّل صفحات وخطوط مصحف المدينة QCF4 (1441 هـ - مجمع الملك فهد)
/// يحمّل الخطوط المطلوبة فقط عند الحاجة من حزمة التطبيق (أوفلاين 100% وسريع جداً)
class Qcf4Service {
  Qcf4Service._();
  static final Qcf4Service instance = Qcf4Service._();

  Map<int, Qcf4Page>? _pages;
  final Set<String> _loadedFonts = {};
  final Map<String, Future<void>> _loadingFutures = {};

  Future<Map<int, Qcf4Page>> loadAllPages() async {
    if (_pages != null) return _pages!;
    final raw = await rootBundle.loadString('assets/data/qcf4_pages.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final map = <int, Qcf4Page>{};
    decoded.forEach((k, v) {
      final p = int.tryParse(k);
      if (p != null && v is Map<String, dynamic>) {
        map[p] = Qcf4Page.fromJson(p, v);
      }
    });
    _pages = map;
    return map;
  }

  bool isFontLoaded(String fontKey) => _loadedFonts.contains(fontKey);

  bool arePageFontsLoaded(Qcf4Page page) =>
      page.requiredFontKeys.every(_loadedFonts.contains);

  Future<void> ensureFontLoaded(String fontKey) {
    if (_loadedFonts.contains(fontKey)) return Future.value();
    return _loadingFutures.putIfAbsent(fontKey, () async {
      final family = fontKey == 'QB' ? 'QCF4_QBSML' : 'QCF4_Hafs_$fontKey';
      final assetPath = fontKey == 'QB'
          ? 'assets/qcf4/fonts/QCF4_QBSML.ttf'
          : 'assets/qcf4/fonts/QCF4_Hafs_${fontKey}_W.ttf';
      final data = await rootBundle.load(assetPath);
      final loader = FontLoader(family)..addFont(Future.value(data));
      await loader.load();
      _loadedFonts.add(fontKey);
      _loadingFutures.remove(fontKey);
    });
  }

  Future<void> ensurePageFonts(int pageNumber) async {
    final pages = await loadAllPages();
    final page = pages[pageNumber.clamp(1, 604)];
    if (page == null) return;
    await Future.wait(page.requiredFontKeys.map(ensureFontLoaded));
    // تحميل مسبق لثلاث صفحات قبل وبعد الصفحة الحالية لتقليب فوري وخفيف للغاية
    preloadAdjacentFonts(pageNumber);
  }

  void preloadAdjacentFonts(int pageNumber) {
    final pages = _pages;
    if (pages == null) return;
    for (final delta in const [-1, 1, -2, 2, -3, 3]) {
      final adj = pageNumber + delta;
      if (adj >= 1 && adj <= 604) {
        final p = pages[adj];
        if (p != null) {
          for (final fk in p.requiredFontKeys) {
            if (!_loadedFonts.contains(fk)) {
              ensureFontLoaded(fk);
            }
          }
        }
      }
    }
  }
}
