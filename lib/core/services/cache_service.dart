import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// خدمة التخزين المؤقت المحلي الدائم (JSON Cache)
class CacheService {
  CacheService._();
  static final CacheService instance = CacheService._();

  Directory? _cacheDir;

  Future<Directory> _ensureDir() async {
    if (_cacheDir != null && await _cacheDir!.exists()) {
      return _cacheDir!;
    }
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/noor_cache');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  String _safeFileName(String key) {
    final sanitized = key.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return '$sanitized.json';
  }

  Future<void> writeJson(String key, Object data) async {
    try {
      final dir = await _ensureDir();
      final file = File('${dir.path}/${_safeFileName(key)}');
      await file.writeAsString(jsonEncode(data), flush: true);
    } catch (_) {
      // تجاهل أخطاء الكتابة على المنصات المؤقتة أو الاختبارات
    }
  }

  Future<dynamic> readJson(String key) async {
    try {
      final dir = await _ensureDir();
      final file = File('${dir.path}/${_safeFileName(key)}');
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      if (content.isEmpty) return null;
      return jsonDecode(content);
    } catch (_) {
      return null;
    }
  }

  Future<int> getCacheSizeBytes() async {
    try {
      final dir = await _ensureDir();
      var total = 0;
      await for (final entity in dir.list(recursive: true)) {
        if (entity is File) {
          total += await entity.length();
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<String> getFormattedCacheSize() async {
    final bytes = await getCacheSizeBytes();
    if (bytes < 1024) return '$bytes بايت';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} ك.ب';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} م.ب';
  }

  Future<void> clearCache() async {
    try {
      final dir = await _ensureDir();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      _cacheDir = null;
    } catch (_) {}
  }
}
