import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/qcf4_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/mushaf_style.dart';
import '../../core/utils/arabic_text_utils.dart';
import '../../core/widgets/ayah_badge.dart';
import '../../models/surah_model.dart';
import 'mushaf_page_reader_screen.dart';
import 'quran_search_screen.dart';
import 'tafsir_explorer_screen.dart';
import 'widgets/mushaf_frame.dart';
import 'widgets/reciter_picker_sheet.dart';

/// فهرس المصحف الشريف المصمّم تماماً مثل فهرس المصحف المطبوع الحقيقي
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
  bool _qbReady = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _qbReady = Qcf4Service.instance.isFontLoaded('QB');
    if (!_qbReady) {
      Qcf4Service.instance.ensureFontLoaded('QB').then((_) {
        if (mounted) setState(() => _qbReady = true);
      });
    }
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

  void _openReciterPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReciterPickerSheet(
        selectedReciterId: widget.settings.defaultReciterId,
        onSelected: (reciter) async {
          await widget.settings.setReciterInfo(reciter);
          if (mounted) setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final frame = s.activeMushafFrame;
    final paper = s.activeMushafPaper;

    return Scaffold(
      backgroundColor: paper.background,
      appBar: AppBar(
        backgroundColor: paper.background,
        foregroundColor: paper.textColor,
        title: const Text('فهرس المصحف الشريف'),
        actions: [
          IconButton(
            tooltip: 'محرك البحث في القرآن',
            icon: const Icon(Icons.search_rounded),
            onPressed: _openSearchEngine,
          ),
          IconButton(
            tooltip: 'اختر القارئ (٢١٥+ قارئاً)',
            icon: const Icon(Icons.headphones_rounded),
            onPressed: _openReciterPicker,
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
                    // شريط علوي مختصر لاستكمال المصحف والبحث
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: frame.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              onPressed: () => _openPage(s.lastMushafPage),
                              icon: const Icon(Icons.menu_book_rounded, size: 18),
                              label: Text(
                                'استكمال ص ${AppConstants.toArabicDigits(s.lastMushafPage)} (${s.lastSurahName})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  paper.isDark ? frame.secondary : frame.dark,
                              side: BorderSide(color: frame.primary),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            onPressed: _openSearchEngine,
                            icon: const Icon(Icons.search_rounded, size: 18),
                            label: const Text('بحث', style: TextStyle(fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ),
                    TabBar(
                      controller: _tabs,
                      labelColor: paper.isDark ? frame.secondary : frame.dark,
                      unselectedLabelColor: paper.mutedText,
                      indicatorColor: frame.primary,
                      indicatorWeight: 3,
                      labelStyle: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                      tabs: [
                        const Tab(text: 'السور'),
                        const Tab(text: 'الأجزاء'),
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
                          _buildPrintedSurahIndex(frame, paper),
                          _buildPrintedJuzIndex(frame, paper),
                          _buildKhatmahTab(frame, paper),
                          _buildBookmarksTab(frame, paper),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  /// فهرس السور بتصميم جدول المصحف المطبوع تماماً (م | السورة | نوعها | آياتها | ص)
  Widget _buildPrintedSurahIndex(
    MushafFrameStyle frame,
    MushafPaperStyle paper,
  ) {
    final list = _filteredSurahs;
    final headerBg =
        paper.isDark ? frame.primary.withValues(alpha: 0.35) : frame.primary;
    final altBg = paper.isDark
        ? Colors.white.withValues(alpha: 0.04)
        : frame.primary.withValues(alpha: 0.07);

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      child: MushafOrnateFrame(
        frame: frame,
        paper: paper,
        juzTitle: 'فهرس السور',
        surahTitle: 'المصحف الشريف',
        pageNumber: widget.settings.lastMushafPage,
        child: Column(
          children: [
            // حقل تصفية رقيق داخل الفهرس
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(color: paper.textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم السورة أو رقمها...',
                  hintStyle: TextStyle(color: paper.mutedText, fontSize: 12),
                  prefixIcon: Icon(Icons.search_rounded,
                      size: 18, color: frame.primary),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  filled: true,
                  fillColor: altBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: frame.primary.withValues(alpha: 0.35)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: frame.primary.withValues(alpha: 0.35)),
                  ),
                ),
              ),
            ),
            // ترويسة الجدول المطبوع
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
              decoration: BoxDecoration(
                color: headerBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                border: Border.all(color: frame.dark, width: 1),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Text('م',
                        textAlign: TextAlign.center,
                        style: _headerCellStyle),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text('اسم السورة', style: _headerCellStyle),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text('نوعها',
                        textAlign: TextAlign.center,
                        style: _headerCellStyle),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('آياتها',
                        textAlign: TextAlign.center,
                        style: _headerCellStyle),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('ص',
                        textAlign: TextAlign.center,
                        style: _headerCellStyle),
                  ),
                  SizedBox(width: 32),
                ],
              ),
            ),
            // صفوف الفهرس
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: frame.dark, width: 1),
                    right: BorderSide(color: frame.dark, width: 1),
                    bottom: BorderSide(color: frame.dark, width: 1),
                  ),
                ),
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, idx) {
                    final surah = list[idx];
                    final isEven = idx.isEven;
                    return InkWell(
                      onTap: () => _openPage(surah.startPage),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: isEven ? Colors.transparent : altBg,
                          border: Border(
                            bottom: BorderSide(
                              color: frame.primary.withValues(alpha: 0.25),
                              width: 0.7,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: frame.primary.withValues(alpha: 0.22),
                                    width: 0.7,
                                  ),
                                ),
                              ),
                              child: Text(
                                AppConstants.toArabicDigits(surah.number),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: paper.isDark
                                      ? frame.secondary
                                      : frame.dark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: frame.primary.withValues(alpha: 0.22),
                                      width: 0.7,
                                    ),
                                  ),
                                ),
                                child: _qbReady
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          String.fromCharCode(
                                            0xF100 + (surah.number - 1),
                                          ),
                                          style: TextStyle(
                                            fontFamily: 'QCF4_QBSML',
                                            fontSize: 22,
                                            color: paper.textColor,
                                            height: 1.0,
                                          ),
                                        ),
                                      )
                                    : Text(
                                        surah.arabicName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'AmiriQuran',
                                          fontSize: 17,
                                          color: paper.textColor,
                                          height: 1.25,
                                        ),
                                      ),
                              ),
                            ),
                            Container(
                              width: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: frame.primary.withValues(alpha: 0.22),
                                    width: 0.7,
                                  ),
                                ),
                              ),
                              child: Text(
                                surah.revelationLabel,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: paper.mutedText,
                                ),
                              ),
                            ),
                            Container(
                              width: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: frame.primary.withValues(alpha: 0.22),
                                    width: 0.7,
                                  ),
                                ),
                              ),
                              child: Text(
                                AppConstants.toArabicDigits(surah.ayahCount),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: paper.textColor,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                AppConstants.toArabicDigits(surah.startPage),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: paper.isDark
                                      ? frame.secondary
                                      : frame.dark,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 32,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: 'استماع للسورة',
                                icon: Icon(
                                  Icons.play_circle_outline_rounded,
                                  size: 20,
                                  color: frame.primary,
                                ),
                                onPressed: () {
                                  QuranAudioService.instance.playSurah(
                                    surahNumber: surah.number,
                                    surahName: surah.cleanName,
                                    reciter: widget.settings.activeReciter,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'جاري تشغيل سورة ${surah.cleanName} بصوت ${widget.settings.activeReciter.name}',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// فهرس الأجزاء الثلاثين بتصميم جدول المصحف المطبوع
  Widget _buildPrintedJuzIndex(
    MushafFrameStyle frame,
    MushafPaperStyle paper,
  ) {
    final headerBg =
        paper.isDark ? frame.primary.withValues(alpha: 0.35) : frame.primary;
    final altBg = paper.isDark
        ? Colors.white.withValues(alpha: 0.04)
        : frame.primary.withValues(alpha: 0.07);

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      child: MushafOrnateFrame(
        frame: frame,
        paper: paper,
        juzTitle: 'فهرس الأجزاء',
        surahTitle: 'ثلاثون جزءاً',
        pageNumber: widget.settings.lastMushafPage,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              decoration: BoxDecoration(
                color: headerBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                border: Border.all(color: frame.dark, width: 1),
              ),
              child: const Row(
                children: [
                  Expanded(flex: 3, child: Text('الجزء', style: _headerCellStyle)),
                  Expanded(
                    flex: 3,
                    child: Text('بداية السورة', style: _headerCellStyle),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('الآية',
                        textAlign: TextAlign.center,
                        style: _headerCellStyle),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('ص',
                        textAlign: TextAlign.center,
                        style: _headerCellStyle),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: frame.dark, width: 1),
                    right: BorderSide(color: frame.dark, width: 1),
                    bottom: BorderSide(color: frame.dark, width: 1),
                  ),
                ),
                child: ListView.builder(
                  itemCount: 30,
                  itemBuilder: (_, idx) {
                    final juz = idx + 1;
                    SurahModel? startSurah;
                    int startAyah = 1;
                    int startPage = 1;
                    for (final s in _surahs) {
                      final match = s.ayahs.where((a) => a.juz == juz);
                      if (match.isNotEmpty) {
                        startSurah = s;
                        startAyah = match.first.numberInSurah;
                        startPage = match.first.page;
                        break;
                      }
                    }
                    return InkWell(
                      onTap: () => _openPage(startPage),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: idx.isEven ? Colors.transparent : altBg,
                          border: Border(
                            bottom: BorderSide(
                              color: frame.primary.withValues(alpha: 0.25),
                              width: 0.7,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(left: 6),
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: frame.primary.withValues(alpha: 0.22),
                                      width: 0.7,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  ArabicTextUtils.juzTitle(juz),
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: paper.textColor,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Container(
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: frame.primary.withValues(alpha: 0.22),
                                      width: 0.7,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  startSurah?.cleanName ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'AmiriQuran',
                                    fontSize: 15.5,
                                    color: paper.textColor,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              width: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: frame.primary.withValues(alpha: 0.22),
                                    width: 0.7,
                                  ),
                                ),
                              ),
                              child: Text(
                                AppConstants.toArabicDigits(startAyah),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 13,
                                  color: paper.mutedText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                AppConstants.toArabicDigits(startPage),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: paper.isDark
                                      ? frame.secondary
                                      : frame.dark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKhatmahTab(MushafFrameStyle frame, MushafPaperStyle paper) {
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
                Text(
                  'متابعة ختمة القرآن الكريم',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: frame.dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'وصلت إلى صفحة ${AppConstants.toArabicDigits(s.khatmahCurrentPage)} من ٦٠٤ ($pct%)',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 12,
                    color: frame.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'خطة الختم: ${AppConstants.toArabicDigits(s.khatmahTargetDays)} يوماً • الورد اليومي: ${AppConstants.toArabicDigits(s.khatmahDailyPages)} صفحة',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: frame.primary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: frame.primary),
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
        Text(
          'اختر مدة ختمة جديدة',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: paper.textColor,
          ),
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
              selectedColor: frame.primary,
              labelStyle: TextStyle(
                color: sel ? Colors.white : null,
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

  Widget _buildBookmarksTab(MushafFrameStyle frame, MushafPaperStyle paper) {
    final bookmarks = widget.settings.bookmarks;
    if (bookmarks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'لم تحفظ أي علامات مرجعية بعد.\nاضغط على «التفسير» أسفل أي صفحة مصحف لحفظ آية.',
            textAlign: TextAlign.center,
            style: TextStyle(color: paper.mutedText, height: 1.7),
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
        final ayah = surah.ayahs.firstWhere(
          (a) => a.numberInSurah == bm.ayahNumber,
          orElse: () => surah.ayahs.first,
        );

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
              style: const TextStyle(fontFamily: 'UthmanicHafs', fontSize: 17),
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

const TextStyle _headerCellStyle = TextStyle(
  fontFamily: 'Cairo',
  fontSize: 11.5,
  fontWeight: FontWeight.w800,
  color: Colors.white,
);
