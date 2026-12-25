import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../constants/app_constants.dart';

/// خدمة تحميل وتخزين صفحات المصحف المدني الحقيقية (1260×2038 PNG شفافة) أوفلاين للأبد
class MushafPageCacheService {
  MushafPageCacheService._();
  static final MushafPageCacheService instance = MushafPageCacheService._();

  static const Set<int> bundledPages = {1, 2, 293};

  Directory? _dir;
  final http.Client _client = http.Client();
  final Map<int, Future<Uint8List?>> _inFlight = {};

  bool isBundled(int page) => bundledPages.contains(page);

  String pageFileName(int page) => 'page${page.toString().padLeft(3, '0')}.png';

  String pageUrl(int page) =>
      '${AppConstants.mushafPageCdn}/${pageFileName(page)}';

  Future<Directory> _ensureDir() async {
    if (_dir != null && await _dir!.exists()) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/noor_mushaf_pages');
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d;
    return d;
  }

  /// قراءة بايتات الصفحة (أصول مدمجة -> كاش محلي دائم -> تحميل وحفظ دائم)
  Future<Uint8List?> getPageBytes(int page) {
    final p = page.clamp(1, 604);
    if (_inFlight.containsKey(p)) return _inFlight[p]!;
    final future = _loadPageInternal(p).whenComplete(() => _inFlight.remove(p));
    _inFlight[p] = future;
    return future;
  }

  Future<Uint8List?> _loadPageInternal(int page) async {
    if (isBundled(page)) {
      try {
        final data = await rootBundle.load('assets/mushaf/${pageFileName(page)}');
        return data.buffer.asUint8List();
      } catch (_) {}
    }

    try {
      final dir = await _ensureDir();
      final file = File('${dir.path}/${pageFileName(page)}');
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        if (bytes.length > 1000) return bytes;
      }
    } catch (_) {}

    // تحميل من CDN الرسمي وتخزين دائم
    try {
      final res = await _client
          .get(Uri.parse(pageUrl(page)))
          .timeout(const Duration(seconds: 18));
      if (res.statusCode == 200 && res.bodyBytes.length > 1000) {
        try {
          final dir = await _ensureDir();
          final file = File('${dir.path}/${pageFileName(page)}');
          await file.writeAsBytes(res.bodyBytes, flush: true);
        } catch (_) {}
        return res.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  /// تحميل مسبق صامت للصفحات المجاورة لتقليب فوري بلا انتظار
  void prefetchNeighbors(int page) {
    for (final p in [page + 1, page + 2, page - 1]) {
      if (p >= 1 && p <= 604) {
        getPageBytes(p);
      }
    }
  }

  /// عدد الصفحات المحملة أوفلاين حالياً (من 604)
  Future<int> countCachedPages() async {
    final set = <int>{...bundledPages};
    try {
      final dir = await _ensureDir();
      await for (final e in dir.list()) {
        if (e is File) {
          final name = e.uri.pathSegments.last;
          final m = RegExp(r'page(\d{3})\.png').firstMatch(name);
          if (m != null) {
            final num = int.tryParse(m.group(1)!);
            if (num != null && num >= 1 && num <= 604) set.add(num);
          }
        }
      }
    } catch (_) {}
    return set.length;
  }

  /// تحميل جميع صفحات المصحف (604) للعمل الكامل بدون إنترنت
  Future<int> downloadAllPages({
    required void Function(int done, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    const total = 604;
    var done = 0;
    final dir = await _ensureDir();

    // تحميل متوازن على دفعات 4 صفحات بالتوازي لسرعة ممتازة
    for (var start = 1; start <= total; start += 4) {
      if (isCancelled?.call() == true) break;
      final batch = <Future<void>>[];
      for (var p = start; p < start + 4 && p <= total; p++) {
        batch.add(() async {
          if (isBundled(p)) {
            done++;
            return;
          }
          final file = File('${dir.path}/${pageFileName(p)}');
          if (await file.exists() && await file.length() > 1000) {
            done++;
            return;
          }
          final bytes = await _loadPageInternal(p);
          if (bytes != null) done++;
        }());
      }
      await Future.wait(batch);
      onProgress(done, total);
    }
    return done;
  }
}
