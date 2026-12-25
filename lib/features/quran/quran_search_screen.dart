import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text_utils.dart';
import '../../../models/surah_model.dart';
import 'mushaf_page_reader_screen.dart';
import 'tafsir_explorer_screen.dart';

class _SearchResult {
  final SurahModel surah;
  final AyahModel ayah;
  final int occurrences;
  final int words;

  const _SearchResult({
    required this.surah,
    required this.ayah,
    required this.occurrences,
    required this.words,
  });
}

/// محرك البحث الذكي الشامل في القرآن الكريم (يبحث بدون تشكيل ويوحد الهمزات)
/// يعرض كافة بيانات الآية وتكرار الكلمة، وبالضغط يفتح صفحة المصحف مباشرة مع تمييز الآية
class QuranSearchScreen extends StatefulWidget {
  final SettingsController settings;
  final List<SurahModel> allSurahs;

  const QuranSearchScreen({
    super.key,
    required this.settings,
    required this.allSurahs,
  });

  @override
  State<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends State<QuranSearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  late final List<({SurahModel surah, AyahModel ayah, String norm, int words})>
      _index;
  List<_SearchResult> _results = [];
  int _totalOccurrences = 0;
  int _uniqueSurahs = 0;
  String _filterType = 'all'; // all | meccan | medinan
  String _activeQuery = '';

  @override
  void initState() {
    super.initState();
    _index = [];
    for (final s in widget.allSurahs) {
      for (final a in s.ayahs) {
        final raw = a.displayText(s.number);
        _index.add((
          surah: s,
          ayah: a,
          norm: ArabicTextUtils.normalize(raw),
          words: ArabicTextUtils.wordCount(raw),
        ));
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _runSearch(String query, {bool saveHistory = false}) {
    final normQ = ArabicTextUtils.normalize(query);
    setState(() {
      _activeQuery = query.trim();
      if (normQ.isEmpty) {
        _results = [];
        _totalOccurrences = 0;
        _uniqueSurahs = 0;
        return;
      }

      final found = <_SearchResult>[];
      var occ = 0;
      final surahSet = <int>{};

      for (final item in _index) {
        if (_filterType == 'meccan' && !item.surah.isMeccan) continue;
        if (_filterType == 'medinan' && item.surah.isMeccan) continue;

        final count = ArabicTextUtils.countOccurrences(item.norm, normQ);
        if (count > 0) {
          found.add(
            _SearchResult(
              surah: item.surah,
              ayah: item.ayah,
              occurrences: count,
              words: item.words,
            ),
          );
          occ += count;
          surahSet.add(item.surah.number);
        }
      }

      _results = found;
      _totalOccurrences = occ;
      _uniqueSurahs = surahSet.length;
    });

    if (saveHistory && query.trim().length >= 2) {
      widget.settings.addRecentQuranSearch(query.trim());
    }
  }

  void _openResult(_SearchResult r) {
    if (_activeQuery.length >= 2) {
      widget.settings.addRecentQuranSearch(_activeQuery);
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MushafPageReaderScreen(
          settings: widget.settings,
          allSurahs: widget.allSurahs,
          initialPage: r.ayah.page,
          highlightSurahNumber: r.surah.number,
          highlightAyahNumber: r.ayah.numberInSurah,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final recents = widget.settings.recentQuranSearches;
    final suggestions = ['الرحمن', 'الصبر', 'الكرسي', 'الجنة', 'التقوى', 'الرزق'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('محرك البحث في القرآن'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (v) => _runSearch(v),
              onSubmitted: (v) => _runSearch(v, saveHistory: true),
              decoration: InputDecoration(
                hintText: 'ابحث عن أي كلمة أو جزء من آية (بدون تشكيل)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _ctrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _ctrl.clear();
                          _runSearch('');
                        },
                      ),
                filled: true,
                fillColor: cs.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: cs.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: cs.outline),
                ),
              ),
            ),
          ),

          // فلاتر مكية / مدنية
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _FilterPill(
                  label: 'الكل',
                  selected: _filterType == 'all',
                  onTap: () {
                    setState(() => _filterType = 'all');
                    _runSearch(_ctrl.text);
                  },
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'مكية',
                  selected: _filterType == 'meccan',
                  onTap: () {
                    setState(() => _filterType = 'meccan');
                    _runSearch(_ctrl.text);
                  },
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'مدنية',
                  selected: _filterType == 'medinan',
                  onTap: () {
                    setState(() => _filterType = 'medinan');
                    _runSearch(_ctrl.text);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // إحصائيات البحث الدقيقة
          if (_activeQuery.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MiniStat('الآيات', _results.length),
                    _MiniStat('التكرار', _totalOccurrences),
                    _MiniStat('السور', _uniqueSurahs),
                  ],
                ),
              ),
            ),

          Expanded(
            child: _activeQuery.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'كلمات شائعة للبحث السريع',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: suggestions.map((word) {
                          return ActionChip(
                            label: Text(word),
                            onPressed: () {
                              _ctrl.text = word;
                              _runSearch(word, saveHistory: true);
                            },
                          );
                        }).toList(),
                      ),
                      if (recents.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'عمليات البحث الأخيرة',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            TextButton(
                              onPressed: () {
                                widget.settings.clearRecentQuranSearches();
                                setState(() {});
                              },
                              child: const Text('مسح الكل'),
                            ),
                          ],
                        ),
                        ...recents.map(
                          (q) => ListTile(
                            leading: const Icon(Icons.history_rounded),
                            title: Text(q),
                            onTap: () {
                              _ctrl.text = q;
                              _runSearch(q);
                            },
                          ),
                        ),
                      ],
                    ],
                  )
                : _results.isEmpty
                    ? Center(
                        child: Text(
                          'لا توجد نتائج مطابقة لـ «$_activeQuery»',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final r = _results[idx];
                          final ayahText = r.ayah.displayText(r.surah.number);
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => _openResult(r),
                              child: Padding(
                                padding: const EdgeInsets.all(15),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // رأس البطاقة بجميع البيانات
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _MetaTag(
                                          text: 'سورة ${r.surah.cleanName}',
                                          bg: cs.primary,
                                          fg: Colors.white,
                                        ),
                                        _MetaTag(
                                          text:
                                              'آية ${AppConstants.toArabicDigits(r.ayah.numberInSurah)}',
                                          bg: cs.secondaryContainer,
                                          fg: cs.onSecondaryContainer,
                                        ),
                                        _MetaTag(
                                          text:
                                              'ص ${AppConstants.toArabicDigits(r.ayah.page)}',
                                          bg: cs.primaryContainer,
                                          fg: cs.onPrimaryContainer,
                                        ),
                                        _MetaTag(
                                          text:
                                              'ج ${AppConstants.toArabicDigits(r.ayah.juz)}',
                                          bg: cs.surfaceContainerHighest,
                                          fg: cs.onSurface,
                                        ),
                                        _MetaTag(
                                          text: r.surah.revelationLabel,
                                          bg: cs.surfaceContainerHighest,
                                          fg: cs.onSurface,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      ayahText,
                                      textAlign: TextAlign.justify,
                                      style: AppTheme.quranStyle(
                                        context,
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${ArabicTextUtils.hizbLabel(r.ayah.hizbQuarter)} • ${AppConstants.toArabicDigits(r.words)} كلمة • تكرار: ${AppConstants.toArabicDigits(r.occurrences)}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: cs.onSurfaceVariant,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'تفسير الآية',
                                          icon: Icon(
                                            Icons.auto_stories_rounded,
                                            color: cs.primary,
                                            size: 20,
                                          ),
                                          onPressed: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    TafsirExplorerScreen(
                                                  settings: widget.settings,
                                                  allSurahs: widget.allSurahs,
                                                  initialSurahNumber:
                                                      r.surah.number,
                                                  initialAyahNumber:
                                                      r.ayah.numberInSurah,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          tooltip: 'نسخ',
                                          icon: const Icon(Icons.copy_rounded,
                                              size: 19),
                                          onPressed: () {
                                            Clipboard.setData(
                                              ClipboardData(
                                                text:
                                                    '﴿$ayahText﴾\n[سورة ${r.surah.cleanName}: ${r.ayah.numberInSurah} - ص ${r.ayah.page}]',
                                              ),
                                            );
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text('تم نسخ الآية'),
                                              ),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          tooltip: 'مشاركة',
                                          icon: const Icon(Icons.share_rounded,
                                              size: 19),
                                          onPressed: () {
                                            SharePlus.instance.share(
                                              ShareParams(
                                                text:
                                                    '﴿$ayahText﴾\n[سورة ${r.surah.cleanName}: ${r.ayah.numberInSurah} - ص ${r.ayah.page}]\n\nعبر تطبيق ${AppConstants.appName}',
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'اضغط لفتح صفحة ${AppConstants.toArabicDigits(r.ayah.page)} في المصحف ←',
                                        style: TextStyle(
                                          color: cs.secondary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: cs.primary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : cs.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int count;

  const _MiniStat(this.label, this.count);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          AppConstants.toArabicDigits(count),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11.5)),
      ],
    );
  }
}

class _MetaTag extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _MetaTag({
    required this.text,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
