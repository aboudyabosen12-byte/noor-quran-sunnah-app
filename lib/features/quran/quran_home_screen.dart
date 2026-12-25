import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/utils/arabic_text_utils.dart';
import '../../core/widgets/ayah_badge.dart';
import '../../core/widgets/islamic_card.dart';
import '../../models/surah_model.dart';
import 'mushaf_page_reader_screen.dart';
import 'quran_search_screen.dart';
import 'tafsir_explorer_screen.dart';

class QuranHomeScreen extends StatefulWidget {
  final SettingsController settings;

  const QuranHomeScreen({super.key, required this.settings});

  @override
  State<QuranHomeScreen> createState() => _QuranHomeScreenState();
}

class _QuranHomeScreenState extends State<QuranHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final TextEditingController _searchCtrl = TextEditingController();
  List<SurahModel> _surahs = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _loadQuran();
  }

  Future<void> _loadQuran() async {
    try {
      final data = await IslamicApiService.instance.loadAllSurahs();
      if (mounted) {
        setState(() {
          _surahs = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'تعذر تحميل بيانات المصحف: $e';
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<SurahModel> get _filteredSurahs {
    if (_query.trim().isEmpty) return _surahs;
    final normQ = ArabicTextUtils.normalize(_query);
    return _surahs.where((s) {
      return ArabicTextUtils.normalize(s.cleanName).contains(normQ) ||
          s.englishName.toLowerCase().contains(_query.trim().toLowerCase()) ||
          s.number.toString() == _query.trim();
    }).toList();
  }

  void _openPage(int page, {int? highlightSurah, int? highlightAyah}) {
    if (_surahs.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MushafPageReaderScreen(
          settings: widget.settings,
          allSurahs: _surahs,
          initialPage: page,
          highlightSurahNumber: highlightSurah,
          highlightAyahNumber: highlightAyah,
        ),
      ),
    );
  }

  void _openSearchEngine() {
    if (_surahs.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuranSearchScreen(
          settings: widget.settings,
          allSurahs: _surahs,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المصحف الشريف'),
        actions: [
          IconButton(
            tooltip: 'محرك البحث في القرآن',
            icon: const Icon(Icons.search_rounded),
            onPressed: _openSearchEngine,
          ),
          IconButton(
            tooltip: 'مستكشف التفسير',
            icon: const Icon(Icons.auto_stories_rounded),
            onPressed: _surahs.isEmpty
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TafsirExplorerScreen(
                          settings: s,
                          allSurahs: _surahs,
                          initialSurahNumber: s.lastSurahNumber,
                          initialAyahNumber: s.lastAyahNumber,
                        ),
                      ),
                    );
                  },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: IslamicHeroCard(
                        palette: s.palette,
                        padding: const EdgeInsets.all(16),
                        onTap: () => _openPage(s.lastMushafPage),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.menu_book_rounded,
                                        color: cs.secondary,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 5),
                                      const Text(
                                        'المصحف المصوّر (٦٠٤ صفحات)',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          color: Colors.white70,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'سورة ${s.lastSurahName} • ص ${AppConstants.toArabicDigits(s.lastMushafPage)}',
                                    style: const TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Text(
                                    'برواز وزخارف المصحف المطبوع • تقليب عرضي وطولي',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 11,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: cs.secondary,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Text(
                                'فتح المصحف',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1F1604),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // شريط محرك البحث في القرآن
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _openSearchEngine,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: cs.secondary.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.search_rounded, color: cs.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'ابحث عن أي كلمة أو آية في القرآن الكريم كله...',
                                  style: TextStyle(
                                    color: cs.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'بحث ذكي',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: cs.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TabBar(
                      controller: _tabs,
                      isScrollable: true,
                      tabAlignment: TabAlignment.center,
                      labelColor: cs.primary,
                      indicatorColor: cs.secondary,
                      indicatorWeight: 3,
                      labelStyle: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                      tabs: [
                        const Tab(text: 'السور (١١٤)'),
                        const Tab(text: 'الأجزاء (٣٠)'),
                        const Tab(text: 'الختمة'),
                        Tab(
                          text:
                              'المفضلة (${AppConstants.toArabicDigits(s.bookmarks.length)})',
                        ),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabs,
                        children: [
                          _buildSurahsTab(),
                          _buildJuzTab(),
                          _buildKhatmahTab(),
                          _buildBookmarksTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildSurahsTab() {
    final cs = Theme.of(context).colorScheme;
    final list = _filteredSurahs;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'تصفية السور بالاسم أو الرقم...',
              prefixIcon: const Icon(Icons.filter_list_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor: cs.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: cs.outline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: cs.outline),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final surah = list[index];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _openPage(surah.startPage),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        StarNumberBadge(number: surah.number, size: 46),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                surah.cleanName,
                                style: const TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  _InfoTag(
                                    text: surah.revelationLabel,
                                    color: surah.isMeccan
                                        ? cs.primary
                                        : cs.secondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${AppConstants.toArabicDigits(surah.ayahCount)} آية • ص ${AppConstants.toArabicDigits(surah.startPage)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              surah.englishName,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              'جزء ${AppConstants.toArabicDigits(surah.startJuz)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: cs.primary,
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildJuzTab() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: 30,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final juzNumber = idx + 1;
        SurahModel? startSurah;
        int startPage = 1;
        for (final s in _surahs) {
          final match = s.ayahs.where((a) => a.juz == juzNumber);
          if (match.isNotEmpty) {
            startSurah = s;
            startPage = match.first.page;
            break;
          }
        }
        return Card(
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            leading: StarNumberBadge(number: juzNumber, size: 42),
            title: Text(
              ArabicTextUtils.juzTitle(juzNumber),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: startSurah == null
                ? null
                : Text(
                    'يبدأ من سورة ${startSurah.cleanName} • صفحة ${AppConstants.toArabicDigits(startPage)}',
                  ),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: startSurah == null ? null : () => _openPage(startPage),
          ),
        );
      },
    );
  }

  Widget _buildKhatmahTab() {
    final cs = Theme.of(context).colorScheme;
    final s = widget.settings;
    final progress = (s.khatmahCurrentPage / 604).clamp(0.0, 1.0);
    final pct = (progress * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.workspace_premium_rounded,
                        color: cs.secondary, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'متابعة ختمة القرآن الكريم',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16.5,
                            ),
                          ),
                          Text(
                            'وصلت إلى صفحة ${AppConstants.toArabicDigits(s.khatmahCurrentPage)} من ٦٠٤ ($pct%)',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 12,
                    backgroundColor: cs.surfaceContainerHighest,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'خطة الختم الحالية: ${AppConstants.toArabicDigits(s.khatmahTargetDays)} يوماً • الورد اليومي: ${AppConstants.toArabicDigits(s.khatmahDailyPages)} صفحة يومياً',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => _openPage(s.khatmahCurrentPage),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(
                    'استكمال الورد من ص ${AppConstants.toArabicDigits(s.khatmahCurrentPage)}',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'اختر مدة ختمة جديدة',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [7, 15, 30, 60].map((days) {
            final daily = (604 / days).ceil();
            final sel = s.khatmahTargetDays == days;
            return ChoiceChip(
              label: Text(
                '${AppConstants.toArabicDigits(days)} يوماً (${AppConstants.toArabicDigits(daily)} ص/يوم)',
              ),
              selected: sel,
              selectedColor: cs.primary,
              labelStyle: TextStyle(
                color: sel ? Colors.white : cs.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
              onSelected: (_) {
                s.startKhatmah(days);
                setState(() {});
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBookmarksTab() {
    final cs = Theme.of(context).colorScheme;
    final bookmarks = widget.settings.bookmarks;
    if (bookmarks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bookmark_border_rounded,
                size: 56,
                color: cs.primary.withValues(alpha: 0.45),
              ),
              const SizedBox(height: 12),
              const Text(
                'لم تحفظ أي آيات بعد',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                'اضغط على أي آية داخل المصحف لحفظها هنا والعودة لصفحتها فوراً.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: bookmarks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final bm = bookmarks[idx];
        final surah =
            _surahs[(bm.surahNumber - 1).clamp(0, _surahs.length - 1)];
        final ayah = surah.ayahs
            .firstWhere((a) => a.numberInSurah == bm.ayahNumber, orElse: () => surah.ayahs.first);

        return Card(
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            leading: StarNumberBadge(number: bm.ayahNumber, size: 40),
            title: Text(
              'سورة ${bm.surahName} • آية ${AppConstants.toArabicDigits(bm.ayahNumber)} • ص ${AppConstants.toArabicDigits(ayah.page)}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            subtitle: Text(
              bm.ayahPreview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Amiri', fontSize: 16),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () {
                widget.settings.toggleBookmark(
                  surahNumber: bm.surahNumber,
                  surahName: bm.surahName,
                  ayahNumber: bm.ayahNumber,
                  ayahPreview: bm.ayahPreview,
                );
                setState(() {});
              },
            ),
            onTap: () => _openPage(
              ayah.page,
              highlightSurah: bm.surahNumber,
              highlightAyah: bm.ayahNumber,
            ),
          ),
        );
      },
    );
  }
}

class _InfoTag extends StatelessWidget {
  final String text;
  final Color color;

  const _InfoTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
