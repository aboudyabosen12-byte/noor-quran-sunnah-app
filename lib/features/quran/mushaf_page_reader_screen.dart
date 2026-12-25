import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/islamic_api_service.dart';
import '../../../core/services/qcf4_service.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mushaf_style.dart';
import '../../../core/utils/arabic_text_utils.dart';
import '../../../models/surah_model.dart';
import 'quran_search_screen.dart';
import 'tafsir_explorer_screen.dart';
import 'widgets/mushaf_frame.dart';
import 'widgets/reciter_picker_sheet.dart';

/// المصحف الشريف الموحّد بخط مجمع الملك فهد الرسمي QCF4 (طبعة 1441 هـ - خط عثمان طه)
/// 604 صفحات × 15 سطراً مطابقة للمصحف المطبوع بنسبة 100% — أوفلاين بالكامل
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
  Map<int, Qcf4Page>? _pages;
  late PageController _pageController;
  late ScrollController _verticalController;
  late int _currentPage;
  bool _showChrome = true;
  bool _showAudioBar = false;
  int? _highlightSurah;
  int? _highlightAyah;

  // خريطة سريعة لمعرفة الجزء لكل صفحة دون تحميل ملف إضافي
  late final Map<int, int> _pageJuzMap;

  @override
  void initState() {
    super.initState();
    _pageJuzMap = {};
    for (final s in widget.allSurahs) {
      for (final a in s.ayahs) {
        _pageJuzMap.putIfAbsent(a.page, () => a.juz);
      }
    }

    QuranAudioService.instance.registerSurahNameResolver((surahNumber) {
      final idx = (surahNumber - 1).clamp(0, widget.allSurahs.length - 1);
      return widget.allSurahs[idx].cleanName;
    });

    _currentPage = widget.initialPage.clamp(1, 604);
    _highlightSurah = widget.highlightSurahNumber;
    _highlightAyah = widget.highlightAyahNumber;
    _pageController = PageController(initialPage: _currentPage - 1);
    _verticalController = ScrollController();

    _initQcf4();
  }

  Future<void> _initQcf4() async {
    final map = await Qcf4Service.instance.loadAllPages();
    await Qcf4Service.instance.ensurePageFonts(_currentPage);
    if (!mounted) return;
    setState(() => _pages = map);
    _persistCurrentPage(_currentPage);
  }

  Future<void> _ensureFontsAndRebuild(int page) async {
    await Qcf4Service.instance.ensurePageFonts(page);
    if (mounted) setState(() {});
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
    final qPage = _pages?[page];
    if (qPage != null && qPage.surahs.isNotEmpty) {
      final firstSurah = _surahByNumber(qPage.surahs.first.id);
      widget.settings.saveLastMushafPage(
        page,
        surahNumber: firstSurah.number,
        surahName: firstSurah.cleanName,
        ayahNumber: 1,
      );
      return;
    }
    widget.settings.saveLastMushafPage(page);
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _persistCurrentPage(page);
    _ensureFontsAndRebuild(page);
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
    final qPage = _pages?[_currentPage];
    if (qPage == null) return;
    final seen = <String>{};
    final entries = <(SurahModel, AyahModel)>[];
    for (final line in qPage.lines) {
      for (final t in line.tokens) {
        if (t.surahNumber != null && t.ayahNumber != null) {
          final key = '${t.surahNumber}:${t.ayahNumber}';
          if (seen.add(key)) {
            entries.add((
              _surahByNumber(t.surahNumber!),
              _ayahByKey(t.surahNumber!, t.ayahNumber!),
            ));
          }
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
                          fontFamily: 'AmiriQuran',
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
          final qPage = _pages?[_currentPage];
          if (qPage != null && qPage.surahs.isNotEmpty) {
            final s = _surahByNumber(qPage.surahs.first.id);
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
                      for (var p = 1; p <= 604; p++) {
                        if (_pageJuzMap[p] == juz) {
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
                        '${AppConstants.toArabicDigits(s.number)}. سورة ${s.cleanName}',
                        style: const TextStyle(
                          fontFamily: 'AmiriQuran',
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
    if (_pages == null) {
      return Scaffold(
        backgroundColor: widget.settings.activeMushafPaper.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: widget.settings.activeMushafFrame.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'جاري تجهيز مصحف المدينة الشريف...',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: widget.settings.activeMushafPaper.mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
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

        return Scaffold(
          backgroundColor: paper.background,
          body: SafeArea(
            child: Column(
              children: [
                // شريط أدوات علوي أنيق ومختصر (بدون تكرار أو قص العنوان)
                if (_showChrome)
                  Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: paper.background,
                      border: Border(
                        bottom: BorderSide(
                          color: frame.primary.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'رجوع',
                          icon: Icon(
                            Icons.arrow_forward_rounded,
                            color: paper.textColor,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        IconButton(
                          tooltip: 'الانتقال لصفحة أو سورة',
                          icon: Icon(
                            Icons.menu_book_rounded,
                            color: paper.textColor,
                            size: 21,
                          ),
                          onPressed: _openJumpSheet,
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'البحث في القرآن',
                          icon: Icon(Icons.search_rounded, color: paper.textColor),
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
                          tooltip: isHorizontal
                              ? 'تحويل للعرض الطولي'
                              : 'تحويل للتقليب العرضي',
                          icon: Icon(
                            isHorizontal
                                ? Icons.swap_vert_rounded
                                : Icons.swap_horiz_rounded,
                            color: paper.textColor,
                          ),
                          onPressed: _toggleScrollMode,
                        ),
                        IconButton(
                          tooltip: 'تغيير لون البرواز والأرضية',
                          icon: Icon(
                            Icons.palette_outlined,
                            color: paper.isDark ? frame.secondary : frame.dark,
                          ),
                          onPressed: _openQuickAppearanceSheet,
                        ),
                        IconButton(
                          tooltip: 'تشغيل التلاوة (٢١٥+ قارئاً)',
                          icon: Icon(
                            _showAudioBar
                                ? Icons.volume_up_rounded
                                : Icons.headphones_rounded,
                            color: paper.textColor,
                          ),
                          onPressed: () =>
                              setState(() => _showAudioBar = !_showAudioBar),
                        ),
                      ],
                    ),
                  ),

                // صفحة المصحف المطابقة للمطبوع 100%
                Expanded(
                  child: isHorizontal
                      ? Directionality(
                          textDirection: TextDirection.rtl,
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: 604,
                            onPageChanged: (index) => _onPageChanged(index + 1),
                            itemBuilder: (_, idx) =>
                                _buildQcf4Page(idx + 1, frame, paper),
                          ),
                        )
                      : ListView.builder(
                          controller: _verticalController,
                          itemCount: 604 - _currentPage + 1,
                          itemBuilder: (_, offset) {
                            final pageNumber = _currentPage + offset;
                            return SizedBox(
                              height: MediaQuery.of(context).size.height * 0.88,
                              child: _buildQcf4Page(pageNumber, frame, paper),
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

  /// بناء صفحة مصحف المدينة الحقيقية 1441 هـ بخط QCF4 المطابق للصورتين المرجعيتين
  Widget _buildQcf4Page(
    int pageNumber,
    MushafFrameStyle frame,
    MushafPaperStyle paper,
  ) {
    final qPage = _pages?[pageNumber];
    if (qPage == null) return const SizedBox.shrink();

    final fontsReady = qPage.requiredFontKeys
        .every((fk) => Qcf4Service.instance.isFontLoaded(fk));

    if (!fontsReady) {
      // تحميل سريع أوفلاين من الحزمة (<20ms) ثم تحديث الصفحة فوراً
      Qcf4Service.instance.ensurePageFonts(pageNumber).then((_) {
        if (mounted) setState(() {});
      });
      return Center(
        child: CircularProgressIndicator(
          color: frame.primary,
          strokeWidth: 2,
        ),
      );
    }

    final juzNum = _pageJuzMap[pageNumber] ?? 1;
    final juzTitle = ArabicTextUtils.juzTitle(juzNum);
    final surahNamesHeader = qPage.surahs
        .map((s) => 'سورة ${s.nameArabic}')
        .join('    ');
    final isOpeningSpread = pageNumber == 1 || pageNumber == 2;
    final useQcf4 = widget.settings.mushafFontFamily == 'UthmanicHafs' ||
        widget.settings.mushafFontFamily == 'QCF4';
    final fallbackFamily = widget.settings.mushafFontFamily == 'ScheherazadeNew'
        ? 'ScheherazadeNew'
        : 'AmiriQuran';

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => setState(() => _showChrome = !_showChrome),
      child: MushafOrnateFrame(
        frame: frame,
        paper: paper,
        juzTitle: juzTitle,
        surahTitle: surahNamesHeader,
        pageNumber: pageNumber,
        onHeaderTap: _openJumpSheet,
        onPageTap: _openJumpSheet,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final lineCount = isOpeningSpread ? qPage.lines.length : 15;
            final slotHeight = isOpeningSpread
                ? (constraints.maxHeight * 0.72) / lineCount.clamp(1, 15)
                : constraints.maxHeight / 15.0;
            // توحيد المقاس البصري لجميع الأسطر على الصفحة مع مراعاة عرض الشاشة
            final widthBasedSize = (constraints.maxWidth / 15.8).clamp(15.5, 22.5);
            final heightCap = isOpeningSpread ? slotHeight * 0.54 : slotHeight * 0.52;
            final baseFontSize =
                widthBasedSize < heightCap ? widthBasedSize : heightCap;
            final basmalahSize = (baseFontSize * 0.80).clamp(14.0, 19.5);
            final bannerHeight = (slotHeight * 0.86).clamp(28.0, 40.0);

            final rows = <Widget>[];
            for (final line in qPage.lines) {
              if (line.isSurahHeaderLine) {
                final tok = line.tokens.first;
                final sNum = tok.surahNumber ?? 1;
                final sModel = _surahByNumber(sNum);
                rows.add(
                  SizedBox(
                    height: slotHeight,
                    child: Center(
                      child: MushafSurahBanner(
                        surahName: sModel.arabicName,
                        qcf4HeaderChar: tok.char,
                        frame: frame,
                        paper: paper,
                        height: bannerHeight,
                      ),
                    ),
                  ),
                );
              } else if (line.isBismillahLine) {
                final tok = line.tokens.first;
                rows.add(
                  SizedBox(
                    height: slotHeight,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            tok.char,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: tok.fontFamily,
                              fontSize: basmalahSize,
                              color: paper.textColor,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              } else {
                // أسطر الآيات: نستخدم QCF4 الأصلي أو الخط المختار
                final isCentered =
                    isOpeningSpread || pageNumber >= 602 || line.tokens.length <= 5;
                rows.add(
                  SizedBox(
                    height: slotHeight,
                    width: double.infinity,
                    child: useQcf4
                        ? _Qcf4LineWidget(
                            tokens: line.tokens,
                            fontSize: baseFontSize,
                            paper: paper,
                            frame: frame,
                            centered: isCentered,
                            highlightSurah: _highlightSurah,
                            highlightAyah: _highlightAyah,
                            onTapAyah: (sNum, aNum) {
                              _showAyahSheet(
                                _surahByNumber(sNum),
                                _ayahByKey(sNum, aNum),
                              );
                            },
                          )
                        : _FallbackUnicodeLineWidget(
                            tokens: line.tokens,
                            fontFamily: fallbackFamily,
                            fontSize: baseFontSize * 0.86,
                            paper: paper,
                            frame: frame,
                            centered: isCentered,
                            allSurahs: widget.allSurahs,
                            highlightSurah: _highlightSurah,
                            highlightAyah: _highlightAyah,
                            onTapAyah: (sNum, aNum) {
                              _showAyahSheet(
                                _surahByNumber(sNum),
                                _ayahByKey(sNum, aNum),
                              );
                            },
                          ),
                  ),
                );
              }
            }

            return Column(
              mainAxisAlignment: isOpeningSpread
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceEvenly,
              children: rows,
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomBar(MushafPaperStyle paper, MushafFrameStyle frame) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 6),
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
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              ),
              child: Slider(
                value: _currentPage.toDouble(),
                min: 1,
                max: 604,
                activeColor: frame.primary,
                inactiveColor: frame.primary.withValues(alpha: 0.25),
                onChanged: (v) => setState(() => _currentPage = v.round()),
                onChangeEnd: (v) => _jumpToPage(v.round()),
              ),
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
    final qPage = _pages?[_currentPage];
    final firstSurahNum =
        (qPage != null && qPage.surahs.isNotEmpty) ? qPage.surahs.first.id : 1;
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
            color: frame.primary.withValues(alpha: paper.isDark ? 0.24 : 0.14),
            border: Border(
              top: BorderSide(color: frame.primary.withValues(alpha: 0.4)),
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
                      backgroundColor: frame.dark,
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
                      activeColor: frame.dark,
                      inactiveColor: frame.primary.withValues(alpha: 0.3),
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

/// سطر واحد أصلي بخط مجمع الملك فهد QCF4 (1441 هـ - خط عثمان طه)
/// يستخدم Row باتجاه RTL صريح لضمان ترتيب الكلمات من اليمين إلى اليسار بنسبة 100%
/// (لأن محارف PUA تعاملها خوارزمية Unicode Bidi كيسار-ليمين داخل Text.rich)
class _Qcf4LineWidget extends StatelessWidget {
  final List<Qcf4Token> tokens;
  final double fontSize;
  final MushafPaperStyle paper;
  final MushafFrameStyle frame;
  final bool centered;
  final int? highlightSurah;
  final int? highlightAyah;
  final void Function(int surah, int ayah) onTapAyah;

  const _Qcf4LineWidget({
    required this.tokens,
    required this.fontSize,
    required this.paper,
    required this.frame,
    required this.centered,
    required this.highlightSurah,
    required this.highlightAyah,
    required this.onTapAyah,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = paper.isDark
        ? frame.dark.withValues(alpha: 0.9)
        : frame.badgeBg;
    final badgeTextColor =
        paper.isDark ? paper.textColor : const Color(0xFF0E1012);

    final children = <Widget>[];
    for (final t in tokens) {
      final sNum = t.surahNumber;
      final aNum = t.ayahNumber;
      final isHl = sNum != null &&
          aNum != null &&
          highlightSurah == sNum &&
          highlightAyah == aNum;

      if (t.isAyahEnd && aNum != null) {
        children.add(
          GestureDetector(
            onTap: (sNum != null) ? () => onTapAyah(sNum, aNum) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: MushafAyahRosette(
                ayahNumber: aNum,
                fillColor: isHl ? frame.dark : badgeColor,
                textColor: isHl ? Colors.white : badgeTextColor,
                size: (fontSize * 0.94).clamp(18.0, 26.0),
              ),
            ),
          ),
        );
      } else {
        children.add(
          GestureDetector(
            onTap: (sNum != null && aNum != null)
                ? () => onTapAyah(sNum, aNum)
                : null,
            child: Container(
              color: isHl
                  ? frame.primary.withValues(alpha: 0.28)
                  : Colors.transparent,
              child: Text(
                t.char,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: t.fontFamily,
                  fontSize: fontSize,
                  color: paper.textColor,
                  height: 1.0,
                ),
              ),
            ),
          ),
        );
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// عارض بديل بخط AmiriQuran / ScheherazadeNew (في حال غيّره المستخدم من الإعدادات)
class _FallbackUnicodeLineWidget extends StatelessWidget {
  final List<Qcf4Token> tokens;
  final String fontFamily;
  final double fontSize;
  final MushafPaperStyle paper;
  final MushafFrameStyle frame;
  final bool centered;
  final List<SurahModel> allSurahs;
  final int? highlightSurah;
  final int? highlightAyah;
  final void Function(int surah, int ayah) onTapAyah;

  const _FallbackUnicodeLineWidget({
    required this.tokens,
    required this.fontFamily,
    required this.fontSize,
    required this.paper,
    required this.frame,
    required this.centered,
    required this.allSurahs,
    required this.highlightSurah,
    required this.highlightAyah,
    required this.onTapAyah,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor =
        paper.isDark ? frame.dark.withValues(alpha: 0.9) : frame.badgeBg;
    final badgeTextColor =
        paper.isDark ? paper.textColor : const Color(0xFF0E1012);

    // جمع أرقام الآيات في السطر وعرض النص العربي النظيف بخط AmiriQuran
    final seen = <String>{};
    final items = <Widget>[];
    for (final t in tokens) {
      if (t.surahNumber == null || t.ayahNumber == null) continue;
      final key = '${t.surahNumber}:${t.ayahNumber}';
      if (!seen.add(key)) continue;
      final s = allSurahs[(t.surahNumber! - 1).clamp(0, allSurahs.length - 1)];
      final a = s.ayahs[(t.ayahNumber! - 1).clamp(0, s.ayahs.length - 1)];
      items.add(
        GestureDetector(
          onTap: () => onTapAyah(s.number, a.numberInSurah),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                a.displayText(s.number),
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: fontSize,
                  color: paper.textColor,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 4),
              MushafAyahRosette(
                ayahNumber: a.numberInSurah,
                fillColor: badgeColor,
                textColor: badgeTextColor,
                size: (fontSize * 0.92).clamp(17.0, 24.0),
              ),
              const SizedBox(width: 6),
            ],
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: items),
        ),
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
              const Text('لون البرواز الزخرفي (مطابق للصور)',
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
                    label: Text('مصحف المدينة (QCF4)'),
                  ),
                  ButtonSegment(
                    value: 'Amiri',
                    label: Text('نسخ أميري قرآني'),
                  ),
                  ButtonSegment(
                    value: 'ScheherazadeNew',
                    label: Text('عثماني كلاسيكي'),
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
