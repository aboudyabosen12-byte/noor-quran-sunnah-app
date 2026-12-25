import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/ayah_badge.dart';
import '../../core/widgets/islamic_card.dart';
import '../../models/surah_model.dart';
import 'mushaf_reader_screen.dart';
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
    _tabs = TabController(length: 3, vsync: this);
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
    final q = _query.trim().toLowerCase();
    return _surahs.where((s) {
      return s.cleanName.contains(q) ||
          s.arabicName.contains(q) ||
          s.englishName.toLowerCase().contains(q) ||
          s.number.toString() == q;
    }).toList();
  }

  void _openSurah(SurahModel surah, {int initialAyah = 1}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MushafReaderScreen(
          settings: widget.settings,
          allSurahs: _surahs,
          initialSurahIndex: surah.number - 1,
          initialAyah: initialAyah,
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
        title: const Text('القرآن الكريم'),
        actions: [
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
                        onTap: () {
                          final idx = (s.lastSurahNumber - 1)
                              .clamp(0, _surahs.length - 1);
                          _openSurah(
                            _surahs[idx],
                            initialAyah: s.lastAyahNumber,
                          );
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.bookmark_rounded,
                                        color: cs.secondary,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 5),
                                      const Text(
                                        'متابعة آخر قراءة',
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
                                    'سورة ${s.lastSurahName}',
                                    style: const TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 23,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'الآية رقم ${AppConstants.toArabicDigits(s.lastAyahNumber)} • يعمل كاملاً بدون إنترنت',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 11.5,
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
                                'استكمال',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1F1604),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'ابحث باسم السورة أو رقمها (مثال: الكهف أو 18)...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                          filled: true,
                          fillColor: cs.surface,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: cs.outline),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: cs.outline),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TabBar(
                      controller: _tabs,
                      labelColor: cs.primary,
                      indicatorColor: cs.secondary,
                      indicatorWeight: 3,
                      labelStyle: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                      tabs: [
                        const Tab(text: 'السور (١١٤)'),
                        const Tab(text: 'الأجزاء (٣٠)'),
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
    if (list.isEmpty) {
      return const Center(
        child: Text('لا توجد سورة مطابقة للبحث.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final surah = list[index];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _openSurah(surah),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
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
        int startAyah = 1;
        for (final s in _surahs) {
          final match = s.ayahs.where((a) => a.juz == juzNumber);
          if (match.isNotEmpty) {
            startSurah = s;
            startAyah = match.first.numberInSurah;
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
              'الجزء ${AppConstants.toArabicDigits(juzNumber)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: startSurah == null
                ? null
                : Text(
                    'يبدأ من سورة ${startSurah.cleanName} - آية ${AppConstants.toArabicDigits(startAyah)}',
                  ),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: startSurah == null
                ? null
                : () => _openSurah(startSurah!, initialAyah: startAyah),
          ),
        );
      },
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
                'اضغط على أي آية أثناء القراءة لحفظها هنا والعودة إليها سريعاً.',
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
        return Card(
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            leading: StarNumberBadge(number: bm.ayahNumber, size: 40),
            title: Text(
              'سورة ${bm.surahName} • آية ${AppConstants.toArabicDigits(bm.ayahNumber)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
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
            onTap: () {
              final s = _surahs[
                  (bm.surahNumber - 1).clamp(0, _surahs.length - 1)];
              _openSurah(s, initialAyah: bm.ayahNumber);
            },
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
