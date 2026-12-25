import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../models/hadith_model.dart';
import '../../models/mushaf_page_model.dart';
import '../../models/surah_model.dart';
import '../constants/app_constants.dart';
import 'cache_service.dart';

/// خدمة البيانات الإسلامية الهجينة (تعمل فوراً أوفلاين + تحديث وتخزين دائم من APIs عالمية)
class IslamicApiService {
  IslamicApiService._();
  static final IslamicApiService instance = IslamicApiService._();

  final http.Client _client = http.Client();

  List<SurahModel>? _surahsCache;
  Map<String, List<String>>? _muyassarCache;
  List<ReciterInfo>? _recitersCache;
  Map<int, MushafPageLayout>? _mushafLinesCache;
  final Map<String, List<BookHadith>> _bookMemoryCache = {};

  /// تحميل تخطيط الـ 15 سطراً الدقيق لجميع صفحات المصحف المدني الـ 604 أوفلاين
  Future<Map<int, MushafPageLayout>> loadMushafPageLayouts() async {
    if (_mushafLinesCache != null) return _mushafLinesCache!;
    final raw = await rootBundle.loadString('assets/data/mushaf_lines.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final map = <int, MushafPageLayout>{};
    decoded.forEach((key, value) {
      final pageNum = int.tryParse(key);
      if (pageNum != null && value is Map<String, dynamic>) {
        map[pageNum] = MushafPageLayout.fromJson(pageNum, value);
      }
    });
    _mushafLinesCache = map;
    return map;
  }

  /// تحميل قائمة الـ 215 قارئاً كاملاً (114 سورة) من MP3Quran المدمجة أوفلاين
  Future<List<ReciterInfo>> loadAllReciters() async {
    if (_recitersCache != null) return _recitersCache!;
    try {
      final raw = await rootBundle.loadString('assets/data/reciters_ar.json');
      final decoded = jsonDecode(raw) as List<dynamic>;
      _recitersCache = decoded
          .whereType<Map<String, dynamic>>()
          .map(ReciterInfo.fromJson)
          .where((r) => r.server.isNotEmpty)
          .toList();
      return _recitersCache!;
    } catch (_) {
      return AppConstants.reciters;
    }
  }

  /// تحميل القرآن الكريم كاملاً (114 سورة / 6236 آية) من الأصول المدمجة أوفلاين
  Future<List<SurahModel>> loadAllSurahs() async {
    if (_surahsCache != null) return _surahsCache!;
    final raw = await rootBundle.loadString('assets/data/quran_uthmani.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    _surahsCache = decoded
        .map((e) => SurahModel.fromCompactJson(e as Map<String, dynamic>))
        .toList();
    return _surahsCache!;
  }

  /// تحميل التفسير الميسر كاملاً لجميع السور أوفلاين
  Future<Map<String, List<String>>> _loadMuyassar() async {
    if (_muyassarCache != null) return _muyassarCache!;
    final raw = await rootBundle.loadString('assets/data/tafsir_muyassar.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _muyassarCache = decoded.map(
      (k, v) => MapEntry(k, (v as List<dynamic>).map((e) => e.toString()).toList()),
    );
    return _muyassarCache!;
  }

  /// جلب تفسير آية من أي تفسير معتمد (الميسر أوفلاين، والباقي لايف مع كاش دائم)
  Future<String> fetchAyahTafsir({
    required TafsirEdition edition,
    required int surahNumber,
    required int ayahNumber,
  }) async {
    if (edition.id == 'muyassar') {
      final map = await _loadMuyassar();
      final list = map[surahNumber.toString()];
      if (list != null && ayahNumber >= 1 && ayahNumber <= list.length) {
        return list[ayahNumber - 1];
      }
      return 'التفسير غير متاح لهذه الآية حالياً.';
    }

    final cacheKey = 'tafsir_${edition.id}_${surahNumber}_$ayahNumber';
    final cached = await CacheService.instance.readJson(cacheKey);
    if (cached is Map<String, dynamic> && cached['text'] is String) {
      return cached['text'] as String;
    }

    // 1) تجربة api.quran.com/api/v4 (يدعم ابن كثير، السعدي، الطبري، القرطبي، البغوي، الوسيط)
    try {
      final uri = Uri.parse(
        '${AppConstants.quranComBaseUrl}/tafsirs/${edition.quranComId}/by_ayah/$surahNumber:$ayahNumber',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final rawText = (json['tafsir']?['text'] ?? '').toString();
        final cleaned = AppConstants.removeHtmlTags(rawText);
        if (cleaned.isNotEmpty) {
          await CacheService.instance.writeJson(cacheKey, {'text': cleaned});
          return cleaned;
        }
      }
    } catch (_) {}

    // 2) بديل احتياطي عبر api.alquran.cloud
    if (edition.alQuranId != null) {
      try {
        final uri = Uri.parse(
          '${AppConstants.alQuranBaseUrl}/ayah/$surahNumber:$ayahNumber/${edition.alQuranId}',
        );
        final res = await _client.get(uri).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final text = (json['data']?['text'] ?? '').toString().trim();
          if (text.isNotEmpty) {
            await CacheService.instance.writeJson(cacheKey, {'text': text});
            return text;
          }
        }
      } catch (_) {}
    }

    // 3) في حال عدم وجود إنترنت، نعرض الميسر مع تنويه لطيف
    final fallbackMap = await _loadMuyassar();
    final list = fallbackMap[surahNumber.toString()];
    final muyassar = (list != null && ayahNumber >= 1 && ayahNumber <= list.length)
        ? list[ayahNumber - 1]
        : '';
    if (muyassar.isNotEmpty) {
      return 'تعذر الاتصال لجلب ${edition.name} حالياً (تحقق من الإنترنت).\n\nإليك التفسير الميسر مؤقتاً:\n$muyassar';
    }
    throw Exception('تعذر تحميل التفسير. يرجى التحقق من اتصال الإنترنت.');
  }

  /// تصنيفات موسوعة الأحاديث النبوية المشروحة (HadeethEnc)
  Future<List<HadithCategory>> fetchHadithCategories() async {
    const cacheKey = 'hadeethenc_roots_ar';
    final cached = await CacheService.instance.readJson(cacheKey);

    try {
      final uri = Uri.parse(
        '${AppConstants.hadeethEncBaseUrl}/categories/roots/?language=ar',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
        await CacheService.instance.writeJson(cacheKey, list);
        return list
            .whereType<Map<String, dynamic>>()
            .map(HadithCategory.fromJson)
            .toList();
      }
    } catch (_) {}

    if (cached is List<dynamic>) {
      return cached
          .whereType<Map<String, dynamic>>()
          .map(HadithCategory.fromJson)
          .toList();
    }

    // قائمة افتراضية موثوقة
    return const [
      HadithCategory(id: '1', title: 'القرآن الكريم وعلومه', count: 197),
      HadithCategory(id: '2', title: 'الحديث وعلومه', count: 16),
      HadithCategory(id: '3', title: 'العقيدة', count: 725),
      HadithCategory(id: '4', title: 'الفقه وأصوله', count: 1820),
      HadithCategory(id: '5', title: 'الفضائل والآداب', count: 1022),
      HadithCategory(id: '6', title: 'الدعوة والحسبة', count: 140),
      HadithCategory(id: '7', title: 'السيرة والتاريخ', count: 353),
    ];
  }

  /// قائمة الأحاديث ضمن تصنيف محدد مع ترقيم الصفحات
  Future<({List<HadithSummary> items, int lastPage, int totalItems})>
      fetchHadithsByCategory({
    required String categoryId,
    int page = 1,
    int perPage = 25,
  }) async {
    final cacheKey = 'hadeethenc_cat_${categoryId}_p$page';
    try {
      final uri = Uri.parse(
        '${AppConstants.hadeethEncBaseUrl}/hadeeths/list/?language=ar&category_id=$categoryId&page=$page&per_page=$perPage',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        await CacheService.instance.writeJson(cacheKey, json);
        final data = (json['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(HadithSummary.fromJson)
            .toList();
        final meta = (json['meta'] as Map<String, dynamic>?) ?? const {};
        return (
          items: data,
          lastPage: int.tryParse((meta['last_page'] ?? '1').toString()) ?? 1,
          totalItems: int.tryParse((meta['total_items'] ?? data.length).toString()) ?? data.length,
        );
      }
    } catch (_) {}

    final cached = await CacheService.instance.readJson(cacheKey);
    if (cached is Map<String, dynamic>) {
      final data = (cached['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(HadithSummary.fromJson)
          .toList();
      final meta = (cached['meta'] as Map<String, dynamic>?) ?? const {};
      return (
        items: data,
        lastPage: int.tryParse((meta['last_page'] ?? '1').toString()) ?? 1,
        totalItems: int.tryParse((meta['total_items'] ?? data.length).toString()) ?? data.length,
      );
    }

    throw Exception('تعذر تحميل قائمة الأحاديث. تأكد من اتصال الإنترنت.');
  }

  /// تفاصيل الحديث الكاملة: النص + معاني الكلمات + الشرح المفصل + الفوائد + التخريج
  Future<HadithDetail> fetchHadithDetail(String hadithId) async {
    final cacheKey = 'hadeethenc_one_$hadithId';
    final cached = await CacheService.instance.readJson(cacheKey);
    if (cached is Map<String, dynamic>) {
      return HadithDetail.fromHadeethEncJson(cached);
    }

    final uri = Uri.parse(
      '${AppConstants.hadeethEncBaseUrl}/hadeeths/one/?language=ar&id=$hadithId',
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      await CacheService.instance.writeJson(cacheKey, json);
      return HadithDetail.fromHadeethEncJson(json);
    }
    throw Exception('تعذر تحميل شرح الحديث حالياً.');
  }

  /// تحميل ديوان كامل من دواوين السنة النبوية (الأربعون النووية والقدسية أوفلاين!)
  Future<List<BookHadith>> fetchHadithBook(HadithBookInfo book) async {
    if (_bookMemoryCache.containsKey(book.id)) {
      return _bookMemoryCache[book.id]!;
    }

    if (book.isOfflineBundled) {
      final raw =
          await rootBundle.loadString('assets/data/hadith_${book.id}.json');
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map((e) => BookHadith.fromCompactJson(e, book.name))
          .toList();
      _bookMemoryCache[book.id] = items;
      return items;
    }

    final cacheKey = 'hadith_book_${book.editionKey}';
    final cached = await CacheService.instance.readJson(cacheKey);
    if (cached is List<dynamic> && cached.isNotEmpty) {
      final items = cached
          .whereType<Map<String, dynamic>>()
          .map((e) => BookHadith.fromCompactJson(e, book.name))
          .toList();
      _bookMemoryCache[book.id] = items;
      return items;
    }

    final uri = Uri.parse(
      '${AppConstants.fawazHadithCdn}/${book.editionKey}.min.json',
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 35));
    if (res.statusCode == 200) {
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final hadiths = (json['hadiths'] as List<dynamic>? ?? const []);
      final compact = hadiths.whereType<Map<String, dynamic>>().map((h) {
        final grades = (h['grades'] as List<dynamic>?) ?? const [];
        final firstGrade = grades.isNotEmpty && grades.first is Map
            ? (grades.first['grade'] ?? '').toString()
            : '';
        return {
          'n': (h['hadithnumber'] as num?)?.toInt() ?? 0,
          't': (h['text'] ?? '').toString(),
          'g': firstGrade,
        };
      }).toList();
      await CacheService.instance.writeJson(cacheKey, compact);
      final items = compact
          .map((e) => BookHadith.fromCompactJson(e, book.name))
          .toList();
      _bookMemoryCache[book.id] = items;
      return items;
    }

    throw Exception('تعذر تحميل ${book.name}. يرجى التحقق من اتصال الإنترنت.');
  }

}
