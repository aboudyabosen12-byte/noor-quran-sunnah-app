import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/islamic_api_service.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mushaf_style.dart';
import '../../../core/utils/arabic_text_utils.dart';
import '../../../models/mushaf_page_model.dart';
import '../../../models/surah_model.dart';
import 'quran_search_screen.dart';
import 'tafsir_explorer_screen.dart';
import 'widgets/mushaf_frame.dart';
import 'widgets/reciter_picker_sheet.dart';

/// المصحف الشريف الموحّد (604 صفحات × 15 سطراً مطابقة للمصحف المدني المطبوع 100%)
/// يعمل بالكامل أوفلاين (0ms)، بخط مجمع الملك فهد الرسمي (UthmanicHafs)
/// ويدعم الضغط على أي آية، التقليب العرضي (يمين → يسار) والطولي، وتخصيص البرواز والأرضية
class MushafPageReaderScreen extends StatefulWidget {
  final SettingsController settings;
  final List<SurahModel> allSurahs;
  final int initialPage;
  final int? highlightSurahNumber;
  final int? highlightAyahNumber;

  const MushafPageReaderScreen({
    super.key,
    required this.settings,
    required this.allSurahs,
    this.initialPage = 1,
    this.highlightSurahNumber,
    this.highlightAyahNumber,
  });

  @override
  State<MushafPageReaderScreen> createState() => _MushafPageReaderScreenState();
}

class _MushafPageReaderScreenState extends State<MushafPageReaderScreen> {
  Map<int, MushafPageLayout>? _layouts;
  late PageController _pageController;
  late ScrollController _verticalController;
  late int _currentPage;
  bool _showChrome = true;
  bool _showAudioBar = false;
  int? _highlightSurah;
  int? _highlightAyah;

  @override
  void initState() {
    super.initState();
    QuranAudioService.instance.registerSurahNameResolver((surahNumber) {
      final idx = (surahNumber - 1).clamp(0, widget.allSurahs.length - 1);
      return widget.allSurahs[idx].cleanName;
    });

    _currentPage = widget.initialPage.clamp(1, 604);
    _highlightSurah = widget.highlightSurahNumber;
    _highlightAyah = widget.highlightAyahNumber;
    _pageController = PageController(initialPage: _currentPage - 1);
    _verticalController = ScrollController();

    _loadLayouts();
  }

  Future<void> _loadLayouts() async {
    final map = await IslamicApiService.instance.loadMushafPageLayouts();
    if (!mounted) return;
    setState(() => _layouts = map);
    _persistCurrentPage(_currentPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  SurahModel _surahByNumber(int number) =>
      widget.allSurahs[(number - 1).clamp(0, widget.allSurahs.length - 1)];

  AyahModel _ayahByKey(int surahNum, int ayahNum) {
    final s = _surahByNumber(surahNum);
    return s.ayahs[(ayahNum - 1).clamp(0, s.ayahs.length - 1)];
  }

  void _persistCurrentPage(int page) {
    final layout = _layouts?[page];
    if (layout != null && layout.lines.isNotEmpty) {
      final firstTokens = layout.lines.values.first;
      if (firstTokens.isNotEmpty) {
        final t = firstTokens.first;
        final s = _surahByNumber(t.surahNumber);
        widget.settings.saveLastMushafPage(
          page,
          surahNumber: s.number,
          surahName: s.cleanName,
          ayahNumber: t.ayahNumber,
        );
        return;
      }
    }
    widget.settings.saveLastMushafPage(page);
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _persistCurrentPage(page);
  }

  void _jumpToPage(int page) {
    final target = page.clamp(1, 604);
    _onPageChanged(target);
    if (widget.settings.mushafScrollMode == MushafScrollMode.horizontal &&
        _pageController.hasClients) {
      _pageController.jumpToPage(target - 1);
    }
  }

  void _toggleScrollMode() {
    final next = widget.settings.mushafScrollMode == MushafScrollMode.horizontal
        ? MushafScrollMode.vertical
        : MushafScrollMode.horizontal;
    widget.settings.setMushafScrollMode(next);
    if (next == MushafScrollMode.horizontal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(_currentPage - 1);
        }
      });
    }
  }

  void _openQuickAppearanceSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _QuickMushafAppearanceSheet(settings: widget.settings),
    );
  }

  void _openPageVersesSheet() {
    final layout = _layouts?[_currentPage];
    if (layout == null) return;
    final seen = <String>{};
    final entries = <(SurahModel, AyahModel)>[];
    final sortedKeys = layout.lines.keys.toList()..sort();
    for (final k in sortedKeys) {
      for (final t in layout.lines[k]!) {
        final key = '${t.surahNumber}:${t.ayahNumber}';
        if (seen.add(key)) {
          entries.add((_surahByNumber(t.surahNumber), _ayahByKey(t.surahNumber, t.ayahNumber)));
        }
      }
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(
                'آيات وتفسير صفحة ${AppConstants.toArabicDigits(_currentPage)}',
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                controller: ctrl,
                padding: const EdgeInsets.all(14),
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final (s, a) = entries[idx];
                  return Card(
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: Text(
                        a.displayText(s.number),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontFamily: 'UthmanicHafs',
                          fontSize: 20,
                          height: 1.9,
                        ),
                      ),
                      subtitle: Text(
                        'سورة ${s.cleanName} • آية ${AppConstants.toArabicDigits(a.numberInSurah)} — اضغط للتفسير',
                        style: TextStyle(
                          color: Theme.of(ctx).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _showAyahSheet(s, a);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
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
          final layout = _layouts?[_currentPage];
          if (layout != null && layout.lines.isNotEmpty) {
            final first = layout.lines.values.first.first;
            final s = _surahByNumber(first.surahNumber);
            await QuranAudioService.instance.playSurah(
              surahNumber: s.number,
              surahName: s.cleanName,
              reciter: reciter,
            );
          }
          if (mounted) setState(() => _showAudioBar = true);
        },
      ),
    );
  }

  void _openJumpSheet() {
    final pageCtrl = TextEditingController(text: _currentPage.toString());
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'الانتقال السريع داخل المصحف',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: pageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'رقم الصفحة (1 - 604)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () {
                      final p = int.tryParse(pageCtrl.text.trim());
                      if (p != null && p >= 1 && p <= 604) {
                        Navigator.pop(ctx);
                        _jumpToPage(p);
                      }
                    },
                    child: const Text('انتقال'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'انتقال حسب الجزء',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(30, (idx) {
                  final juz = idx + 1;
                  return ActionChip(
                    label: Text('ج ${AppConstants.toArabicDigits(juz)}'),
                    onPressed: () {
                      final layouts = _layouts;
                      if (layouts == null) return;
                      for (var p = 1; p <= 604; p++) {
                        if (layouts[p]?.juzNumber == juz) {
                          Navigator.pop(ctx);
                          _jumpToPage(p);
                          return;
                        }
                      }
                    },
                  );
                }),
              ),
              const SizedBox(height: 14),
              const Text(
                'انتقال حسب السورة',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
                child: ListView.builder(
                  itemCount: widget.allSurahs.length,
                  itemBuilder: (_, idx) {
                    final s = widget.allSurahs[idx];
                    return ListTile(
                      dense: true,
                      title: Text(
                        '${AppConstants.toArabicDigits(s.number)}. ${s.cleanName}',
                        style: const TextStyle(
                          fontFamily: 'UthmanicHafs',
                          fontSize: 17,
                        ),
                      ),
                      trailing: Text(
                        'ص ${AppConstants.toArabicDigits(s.startPage)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _jumpToPage(s.startPage);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAyahSheet(SurahModel surah, AyahModel ayah) {
    setState(() {
      _highlightSurah = surah.number;
      _highlightAyah = ayah.numberInSurah;
    });
    widget.settings.saveLastMushafPage(
      ayah.page,
      surahNumber: surah.number,
      surahName: surah.cleanName,
      ayahNumber: ayah.numberInSurah,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MushafAyahTafsirSheet(
        settings: widget.settings,
        allSurahs: widget.allSurahs,
        surah: surah,
        ayah: ayah,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_layouts == null) {
      return Scaffold(
        backgroundColor: widget.settings.activeMushafPaper.background,
        body: Center(
          child: CircularProgressIndicator(
            color: widget.settings.activeMushafFrame.primary,
          ),
        ),
      );
    }

    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        final paper = s.activeMushafPaper;
        final frame = s.activeMushafFrame;
        final isHorizontal = s.mushafScrollMode == MushafScrollMode.horizontal;
        final currentLayout = _layouts![_currentPage];
        final firstSurahNum = (currentLayout != null &&
                currentLayout.lines.isNotEmpty &&
                currentLayout.lines.values.first.isNotEmpty)
            ? currentLayout.lines.values.first.first.surahNumber
            : s.lastSurahNumber;
        final currentSurahName = 'سورة ${_surahByNumber(firstSurahNum).cleanName}';

        return Scaffold(
          backgroundColor: paper.background,
          appBar: _showChrome
              ? AppBar(
                  backgroundColor: paper.background,
                  foregroundColor: paper.textColor,
                  elevation: 0,
                  title: GestureDetector(
                    onTap: _openJumpSheet,
                    child: Column(
                      children: [
                        Text(
                          currentSurahName,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: paper.textColor,
                          ),
                        ),
                        Text(
                          'صفحة ${AppConstants.toArabicDigits(_currentPage)} من ٦٠٤ • ${ArabicTextUtils.juzTitle(currentLayout?.juzNumber ?? 1)}',
                          style: TextStyle(
                            fontSize: 10.2,
                            color: paper.mutedText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'البحث في القرآن',
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => QuranSearchScreen(
                              settings: s,
                              allSurahs: widget.allSurahs,
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      tooltip: isHorizontal ? 'تحويل للعرض الطولي' : 'تحويل للتقليب العرضي',
                      icon: Icon(
                        isHorizontal
                            ? Icons.swap_vert_rounded
                            : Icons.swap_horiz_rounded,
                      ),
                      onPressed: _toggleScrollMode,
                    ),
                    IconButton(
                      tooltip: 'تغيير البرواز والأرضية والخط',
                      icon: const Icon(Icons.palette_outlined),
                      onPressed: _openQuickAppearanceSheet,
                    ),
                    IconButton(
                      tooltip: 'تشغيل التلاوة',
                      icon: Icon(
                        _showAudioBar
                            ? Icons.volume_up_rounded
                            : Icons.headphones_rounded,
                      ),
                      onPressed: () =>
                          setState(() => _showAudioBar = !_showAudioBar),
                    ),
                  ],
                )
              : null,
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: isHorizontal
                      ? Directionality(
                          textDirection: TextDirection.rtl,
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: 604,
                            onPageChanged: (index) => _onPageChanged(index + 1),
                            itemBuilder: (_, idx) =>
                                _buildPrinted15LinePage(idx + 1, frame, paper),
                          ),
                        )
                      : ListView.builder(
                          controller: _verticalController,
                          itemCount: 604 - _currentPage + 1,
                          itemBuilder: (_, offset) {
                            final pageNumber = _currentPage + offset;
                            return SizedBox(
                              height: MediaQuery.of(context).size.height * 0.87,
                              child: _buildPrinted15LinePage(
                                pageNumber,
                                frame,
                                paper,
                              ),
                            );
                          },
                        ),
                ),
                if (_showChrome && _showAudioBar)
                  _buildAudioPlayerBar(paper, frame),
                if (_showChrome) _buildBottomBar(paper, frame),
              ],
            ),
          ),
        );
      },
    );
  }

  /// بناء صفحة مصحف المدينة الحقيقية (15 سطراً دقيقاً أوفلاين بالكامل!)
  Widget _buildPrinted15LinePage(
    int pageNumber,
    MushafFrameStyle frame,
    MushafPaperStyle paper,
  ) {
    final layout = _layouts?[pageNumber];
    if (layout == null) return const SizedBox.shrink();

    final firstTokens =
        layout.lines.isNotEmpty ? layout.lines.values.first : const <MushafWordToken>[];
    final firstSurahNum = firstTokens.isNotEmpty
        ? firstTokens.first.surahNumber
        : (layout.surahStarts.isNotEmpty ? layout.surahStarts.first.surahNumber : 1);
    final surahTitle = 'سورة ${_surahByNumber(firstSurahNum).cleanName}';
    final juzTitle = ArabicTextUtils.juzTitle(layout.juzNumber);

    // تحديد موضع وسم ربع الحزب إن بدأ في هذه الصفحة
    String? sideLabel;
    final prevLayout = _layouts?[pageNumber - 1];
    if (prevLayout != null && layout.rubElHizb > prevLayout.rubElHizb) {
      sideLabel = ArabicTextUtils.hizbLabel(layout.rubElHizb);
    }

    // حساب أسطر البانر والبسملة بدقة متناهية مطابقة للمصحف المدني
    final bannerAtLine = <int, int>{}; // lineNum -> surahNumber
    final basmalahAtLine = <int>{};
    for (final st in layout.surahStarts) {
      final hasBasmalahLine = st.surahNumber != 1 && st.surahNumber != 9;
      if (hasBasmalahLine) {
        if (st.firstTextLine - 2 >= 1) {
          bannerAtLine[st.firstTextLine - 2] = st.surahNumber;
        }
        if (st.firstTextLine - 1 >= 1) {
          basmalahAtLine.add(st.firstTextLine - 1);
        }
      } else {
        if (st.firstTextLine - 1 >= 1) {
          bannerAtLine[st.firstTextLine - 1] = st.surahNumber;
        }
      }
    }

    final isOpeningSpread = pageNumber == 1 || pageNumber == 2;
    final fontFamily = widget.settings.mushafFontFamily;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => setState(() => _showChrome = !_showChrome),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
        child: MushafOrnateFrame(
          frame: frame,
          paper: paper,
          juzTitle: juzTitle,
          surahTitle: surahTitle,
          pageNumber: pageNumber,
          sideLabel: sideLabel,
          onHeaderTap: _openJumpSheet,
          onPageTap: _openJumpSheet,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // تحديد عدد الأسطر الفعلية (صفحتا 1 و2 مضغوطتان وجميلتان في الوسط)
              final usedLines = <int>[
                ...layout.lines.keys,
                ...bannerAtLine.keys,
                ...basmalahAtLine,
              ];
              final minLine = isOpeningSpread
                  ? (usedLines.isEmpty ? 1 : usedLines.reduce((a, b) => a < b ? a : b))
                  : 1;
              final maxLine = isOpeningSpread
                  ? (usedLines.isEmpty ? 8 : usedLines.reduce((a, b) => a > b ? a : b))
                  : 15;
              final slotCount = (maxLine - minLine + 1).clamp(1, 15);
              final slotHeight = isOpeningSpread
                  ? (constraints.maxHeight * 0.78) / slotCount
                  : constraints.maxHeight / 15.0;
              final baseFontSize = (slotHeight * 0.56).clamp(15.0, 27.0);

              final rows = <Widget>[];
              for (var line = minLine; line <= maxLine; line++) {
                if (bannerAtLine.containsKey(line)) {
                  final s = _surahByNumber(bannerAtLine[line]!);
                  rows.add(
                    SizedBox(
                      height: slotHeight,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: constraints.maxWidth,
                            child: MushafSurahBanner(
                              surahName: s.arabicName,
                              revelationLabel: s.revelationLabel,
                              ayahCount: s.ayahCount,
                              frame: frame,
                              paper: paper,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                } else if (basmalahAtLine.contains(line)) {
                  rows.add(
                    SizedBox(
                      height: slotHeight,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: baseFontSize * 1.05,
                              color: paper.textColor,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                } else {
                  final tokens = layout.lines[line];
                  if (tokens == null || tokens.isEmpty) {
                    rows.add(SizedBox(height: slotHeight));
                  } else {
                    final isCenteredLine = isOpeningSpread ||
                        pageNumber >= 602 ||
                        tokens.length <= 3;
                    rows.add(
                      SizedBox(
                        height: slotHeight,
                        width: double.infinity,
                        child: _MushafLineWidget(
                          tokens: tokens,
                          fontFamily: fontFamily,
                          fontSize: baseFontSize,
                          paper: paper,
                          frame: frame,
                          centered: isCenteredLine,
                          highlightSurah: _highlightSurah,
                          highlightAyah: _highlightAyah,
                          isBookmarked: widget.settings.isBookmarked,
                          onTapToken: (t) {
                            _showAyahSheet(
                              _surahByNumber(t.surahNumber),
                              _ayahByKey(t.surahNumber, t.ayahNumber),
                            );
                          },
                        ),
                      ),
                    );
                  }
                }
              }

              return Column(
                mainAxisAlignment: isOpeningSpread
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: rows,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(MushafPaperStyle paper, MushafFrameStyle frame) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: paper.background,
        border: Border(
          top: BorderSide(color: frame.primary.withValues(alpha: 0.25)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'الصفحة السابقة',
            onPressed: _currentPage > 1
                ? () => _jumpToPage(_currentPage - 1)
                : null,
            icon: Icon(Icons.chevron_right_rounded, color: paper.textColor),
          ),
          Expanded(
            child: Slider(
              value: _currentPage.toDouble(),
              min: 1,
              max: 604,
              activeColor: frame.primary,
              inactiveColor: frame.primary.withValues(alpha: 0.2),
              onChanged: (v) => setState(() => _currentPage = v.round()),
              onChangeEnd: (v) => _jumpToPage(v.round()),
            ),
          ),
          IconButton(
            tooltip: 'الصفحة التالية',
            onPressed: _currentPage < 604
                ? () => _jumpToPage(_currentPage + 1)
                : null,
            icon: Icon(Icons.chevron_left_rounded, color: paper.textColor),
          ),
          TextButton.icon(
            onPressed: _openPageVersesSheet,
            icon: Icon(
              Icons.auto_stories_rounded,
              size: 16,
              color: paper.isDark ? frame.secondary : frame.dark,
            ),
            label: Text(
              'التفسير',
              style: TextStyle(
                color: paper.isDark ? paper.textColor : frame.dark,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioPlayerBar(MushafPaperStyle paper, MushafFrameStyle frame) {
    final layout = _layouts?[_currentPage];
    final firstSurahNum = (layout != null &&
            layout.lines.isNotEmpty &&
            layout.lines.values.first.isNotEmpty)
        ? layout.lines.values.first.first.surahNumber
        : 1;
    final surah = _surahByNumber(firstSurahNum);

    return ListenableBuilder(
      listenable: QuranAudioService.instance,
      builder: (context, _) {
        final audio = QuranAudioService.instance;
        final activeSurahNum = audio.currentSurah ?? surah.number;
        final activeSurahName = audio.currentSurah != null
            ? audio.currentSurahName
            : surah.cleanName;
        final progress = audio.duration.inMilliseconds > 0
            ? (audio.position.inMilliseconds / audio.duration.inMilliseconds)
                .clamp(0.0, 1.0)
            : 0.0;

        return Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: frame.primary.withValues(alpha: paper.isDark ? 0.24 : 0.11),
            border: Border(
              top: BorderSide(color: frame.primary.withValues(alpha: 0.35)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (audio.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    audio.error!,
                    style:
                        const TextStyle(color: Colors.redAccent, fontSize: 11),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _openReciterPicker,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سورة $activeSurahName • ${widget.settings.activeReciter.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: paper.textColor,
                            ),
                          ),
                          Text(
                            '${widget.settings.activeReciter.style} • اضغط لتبديل القارئ (٢١٥+)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: paper.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final next = audio.playbackRate == 1.0
                          ? 1.25
                          : audio.playbackRate == 1.25
                              ? 1.5
                              : audio.playbackRate == 1.5
                                  ? 0.75
                                  : 1.0;
                      audio.setSpeed(next);
                    },
                    child: Text(
                      '${audio.playbackRate}x',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: paper.isDark ? frame.secondary : frame.dark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded,
                        size: 20, color: paper.mutedText),
                    onPressed: () => setState(() => _showAudioBar = false),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: 'السورة السابقة',
                    icon: Icon(Icons.skip_next_rounded, color: paper.textColor),
                    onPressed: () => audio.skipSurah(-1),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: frame.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      if (audio.currentSurah == activeSurahNum &&
                          (audio.isPlaying || audio.isPaused)) {
                        audio.togglePlayPause();
                      } else {
                        audio.playSurah(
                          surahNumber: surah.number,
                          surahName: surah.cleanName,
                          reciter: widget.settings.activeReciter,
                        );
                      }
                    },
                    icon: audio.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            audio.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                  ),
                  IconButton(
                    tooltip: 'السورة التالية',
                    icon: Icon(Icons.skip_previous_rounded,
                        color: paper.textColor),
                    onPressed: () => audio.skipSurah(1),
                  ),
                  Expanded(
                    child: Slider(
                      value: progress,
                      activeColor: frame.primary,
                      inactiveColor: frame.primary.withValues(alpha: 0.2),
                      onChanged: audio.duration.inMilliseconds > 0
                          ? (v) => audio.seek(
                                Duration(
                                  milliseconds: (v *
                                          audio.duration.inMilliseconds)
                                      .round(),
                                ),
                              )
                          : null,
                    ),
                  ),
                  Text(
                    '${QuranAudioService.formatDuration(audio.position)}/${QuranAudioService.formatDuration(audio.duration)}',
                    style: TextStyle(fontSize: 10, color: paper.mutedText),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// سطر واحد دقيق من مصحف المدينة (مضبوط العرض والارتفاع تلقائياً بدون التفاف)
class _MushafLineWidget extends StatelessWidget {
  final List<MushafWordToken> tokens;
  final String fontFamily;
  final double fontSize;
  final MushafPaperStyle paper;
  final MushafFrameStyle frame;
  final bool centered;
  final int? highlightSurah;
  final int? highlightAyah;
  final bool Function(int surah, int ayah) isBookmarked;
  final ValueChanged<MushafWordToken> onTapToken;

  const _MushafLineWidget({
    required this.tokens,
    required this.fontFamily,
    required this.fontSize,
    required this.paper,
    required this.frame,
    required this.centered,
    required this.highlightSurah,
    required this.highlightAyah,
    required this.isBookmarked,
    required this.onTapToken,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final t in tokens) {
      final isHighlighted =
          highlightSurah == t.surahNumber && highlightAyah == t.ayahNumber;
      final isBm = isBookmarked(t.surahNumber, t.ayahNumber);
      final bg = isHighlighted
          ? frame.secondary.withValues(alpha: 0.36)
          : isBm
              ? frame.primary.withValues(alpha: 0.14)
              : Colors.transparent;

      if (t.isAyahEnd) {
        children.add(
          GestureDetector(
            onTap: () => onTapToken(t),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: paper.isDark
                    ? frame.primary.withValues(alpha: 0.25)
                    : frame.badgeBg,
                border: Border.all(
                  color: paper.isDark ? frame.secondary : frame.dark,
                  width: 1.0,
                ),
              ),
              constraints: BoxConstraints(
                minWidth: (fontSize * 0.92).clamp(18, 25),
                minHeight: (fontSize * 0.92).clamp(18, 25),
              ),
              child: Center(
                child: Text(
                  AppConstants.toArabicDigits(t.ayahNumber),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: (fontSize * (t.ayahNumber >= 100 ? 0.30 : 0.37))
                        .clamp(7.5, 11.0),
                    fontWeight: FontWeight.w800,
                    color: paper.isDark ? paper.textColor : frame.dark,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        );
      } else {
        children.add(
          GestureDetector(
            onTap: () => onTapToken(t),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                t.text,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: fontSize,
                  color: paper.textColor,
                  height: 1.15,
                ),
              ),
            ),
          ),
        );
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final row = Row(
            mainAxisSize: centered ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: centered
                ? MainAxisAlignment.center
                : MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: centered
                ? children
                    .map((w) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: w,
                        ))
                    .toList()
                : children,
          );

          if (centered) {
            return Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: row,
              ),
            );
          }

          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: row,
            ),
          );
        },
      ),
    );
  }
}

class _QuickMushafAppearanceSheet extends StatelessWidget {
  final SettingsController settings;

  const _QuickMushafAppearanceSheet({required this.settings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final s = settings;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'تخصيص مظهر المصحف الشريف',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              MushafMiniPreview(
                frame: s.activeMushafFrame,
                paper: s.activeMushafPaper,
                fontFamily: s.mushafFontFamily,
              ),
              const SizedBox(height: 14),
              const Text('اتجاه التقليب',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              SegmentedButton<MushafScrollMode>(
                segments: const [
                  ButtonSegment(
                    value: MushafScrollMode.horizontal,
                    icon: Icon(Icons.swap_horiz_rounded),
                    label: Text('عرضي (يمين → يسار)'),
                  ),
                  ButtonSegment(
                    value: MushafScrollMode.vertical,
                    icon: Icon(Icons.swap_vert_rounded),
                    label: Text('طولي'),
                  ),
                ],
                selected: {s.mushafScrollMode},
                onSelectionChanged: (set) => s.setMushafScrollMode(set.first),
              ),
              const SizedBox(height: 12),
              const Text('لون البرواز الزخرفي',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MushafThemes.frameStyles.map((f) {
                  final sel = s.mushafFrameId == f.id;
                  return ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: f.primary, radius: 9),
                    label: Text(f.name, style: const TextStyle(fontSize: 11.5)),
                    selected: sel,
                    onSelected: (_) => s.setMushafFrame(f.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Text('لون أرضية الصفحة',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MushafThemes.paperStyles.map((p) {
                  final sel = s.mushafPaperId == p.id;
                  return ChoiceChip(
                    avatar: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: p.background,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey),
                      ),
                    ),
                    label: Text(p.name, style: const TextStyle(fontSize: 11.5)),
                    selected: sel,
                    onSelected: (_) => s.setMushafPaper(p.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Text('خط المصحف الشريف',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'UthmanicHafs',
                    label: Text('حفص الملك فهد'),
                  ),
                  ButtonSegment(
                    value: 'ScheherazadeNew',
                    label: Text('عثماني كلاسيكي'),
                  ),
                  ButtonSegment(
                    value: 'Amiri',
                    label: Text('نسخ أميري'),
                  ),
                ],
                selected: {s.mushafFontFamily},
                onSelectionChanged: (set) => s.setMushafFontFamily(set.first),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MushafAyahTafsirSheet extends StatefulWidget {
  final SettingsController settings;
  final List<SurahModel> allSurahs;
  final SurahModel surah;
  final AyahModel ayah;

  const _MushafAyahTafsirSheet({
    required this.settings,
    required this.allSurahs,
    required this.surah,
    required this.ayah,
  });

  @override
  State<_MushafAyahTafsirSheet> createState() => _MushafAyahTafsirSheetState();
}

class _MushafAyahTafsirSheetState extends State<_MushafAyahTafsirSheet> {
  late TafsirEdition _edition;
  String? _tafsirText;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _edition = widget.settings.activeTafsir;
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final t = await IslamicApiService.instance.fetchAyahTafsir(
        edition: _edition,
        surahNumber: widget.surah.number,
        ayahNumber: widget.ayah.numberInSurah,
      );
      if (mounted) {
        setState(() {
          _tafsirText = t;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _tafsirText = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ayahText = widget.ayah.displayText(widget.surah.number);
    final isBookmarked = widget.settings
        .isBookmarked(widget.surah.number, widget.ayah.numberInSurah);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'سورة ${widget.surah.cleanName} • الآية ${AppConstants.toArabicDigits(widget.ayah.numberInSurah)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${ArabicTextUtils.juzTitle(widget.ayah.juz)} • صفحة ${AppConstants.toArabicDigits(widget.ayah.page)} • ${widget.surah.revelationLabel}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'حفظ الآية',
                    icon: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      color: isBookmarked ? cs.secondary : null,
                    ),
                    onPressed: () {
                      widget.settings.toggleBookmark(
                        surahNumber: widget.surah.number,
                        surahName: widget.surah.cleanName,
                        ayahNumber: widget.ayah.numberInSurah,
                        ayahPreview: ayahText,
                      );
                      setState(() {});
                    },
                  ),
                  IconButton(
                    tooltip: 'نسخ',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(
                          text:
                              '﴿$ayahText﴾\n[${widget.surah.cleanName}: ${widget.ayah.numberInSurah}]\n\n${_edition.name}:\n${_tafsirText ?? ""}',
                        ),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ الآية والتفسير')),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'مشاركة',
                    icon: const Icon(Icons.share_rounded, size: 20),
                    onPressed: () {
                      SharePlus.instance.share(
                        ShareParams(
                          text:
                              '﴿$ayahText﴾\n[سورة ${widget.surah.cleanName}: ${widget.ayah.numberInSurah}]\n\n${_edition.name}:\n${_tafsirText ?? ""}\n\nعبر تطبيق ${AppConstants.appName}',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: AppConstants.tafsirEditions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final ed = AppConstants.tafsirEditions[idx];
                  final selected = ed.id == _edition.id;
                  return ChoiceChip(
                    label: Text(ed.name),
                    selected: selected,
                    selectedColor: cs.primary,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : cs.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                    onSelected: (_) {
                      setState(() => _edition = ed);
                      _fetch();
                    },
                  );
                },
              ),
            ),
            const Divider(height: 18),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: cs.secondary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      ayahText,
                      textAlign: TextAlign.center,
                      style: AppTheme.quranStyle(context, size: 22),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${_edition.name} — ${_edition.author}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: cs.primary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    Text(
                      _tafsirText ?? '',
                      style: AppTheme.naskhStyle(
                        context,
                        size: widget.settings.generalFontSize + 1,
                        height: 1.9,
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            widget.settings.updateKhatmahPage(widget.ayah.page);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تم حفظ تقدم الختمة عند صفحة ${AppConstants.toArabicDigits(widget.ayah.page)}',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: const Text('حفظ بالختمة'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => TafsirExplorerScreen(
                                  settings: widget.settings,
                                  allSurahs: widget.allSurahs,
                                  initialSurahNumber: widget.surah.number,
                                  initialAyahNumber: widget.ayah.numberInSurah,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.open_in_full_rounded),
                          label: const Text('مستكشف التفسير'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
