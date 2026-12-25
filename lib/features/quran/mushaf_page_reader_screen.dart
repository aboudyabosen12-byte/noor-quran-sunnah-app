import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/islamic_api_service.dart';
import '../../../core/services/mushaf_page_cache_service.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mushaf_style.dart';
import '../../../core/utils/arabic_text_utils.dart';
import '../../../models/surah_model.dart';
import 'quran_search_screen.dart';
import 'tafsir_explorer_screen.dart';
import 'widgets/mushaf_frame.dart';
import 'widgets/reciter_picker_sheet.dart';

class _PageAyahEntry {
  final SurahModel surah;
  final AyahModel ayah;

  const _PageAyahEntry({required this.surah, required this.ayah});
}

/// قارئ المصحف المدني الحقيقي (604 صفحات مطابقة تماماً للمصحف المطبوع)
/// يعرض صورة الصفحة الأصلية (PNG شفاف 1260×2038) داخل البرواز الزخرفي القابل للتخصيص
/// مع إمكانية التبديل لنص تفاعلي بخط مجمع الملك فهد (UthmanicHafs) وتقليب عرضي (يمين → يسار) وطولي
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
  late final Map<int, List<_PageAyahEntry>> _pagesMap;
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
    _pagesMap = {};
    for (final s in widget.allSurahs) {
      for (final a in s.ayahs) {
        _pagesMap
            .putIfAbsent(a.page, () => [])
            .add(_PageAyahEntry(surah: s, ayah: a));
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

    _persistCurrentPage(_currentPage);
    if (widget.settings.usePrintedMushafImages) {
      MushafPageCacheService.instance.prefetchNeighbors(_currentPage);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  void _persistCurrentPage(int page) {
    final entries = _pagesMap[page];
    if (entries != null && entries.isNotEmpty) {
      final first = entries.first;
      widget.settings.saveLastMushafPage(
        page,
        surahNumber: first.surah.number,
        surahName: first.surah.cleanName,
        ayahNumber: first.ayah.numberInSurah,
      );
    } else {
      widget.settings.saveLastMushafPage(page);
    }
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _persistCurrentPage(page);
    if (widget.settings.usePrintedMushafImages) {
      MushafPageCacheService.instance.prefetchNeighbors(page);
    }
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
    final entries = _pagesMap[_currentPage] ?? const [];
    if (entries.isEmpty) return;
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
                  final e = entries[idx];
                  return Card(
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: Text(
                        e.ayah.displayText(e.surah.number),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontFamily: 'UthmanicHafs',
                          fontSize: 20,
                          height: 1.9,
                        ),
                      ),
                      subtitle: Text(
                        'سورة ${e.surah.cleanName} • آية ${AppConstants.toArabicDigits(e.ayah.numberInSurah)} — اضغط للتفسير',
                        style: TextStyle(
                          color: Theme.of(ctx).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _showAyahSheet(e.surah, e.ayah);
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
          final entries = _pagesMap[_currentPage] ?? const [];
          if (entries.isNotEmpty) {
            await QuranAudioService.instance.playSurah(
              surahNumber: entries.first.surah.number,
              surahName: entries.first.surah.cleanName,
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
                      for (final entry in _pagesMap.entries) {
                        if (entry.value.any((e) => e.ayah.juz == juz)) {
                          Navigator.pop(ctx);
                          _jumpToPage(entry.key);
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
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        final paper = s.activeMushafPaper;
        final frame = s.activeMushafFrame;
        final isHorizontal = s.mushafScrollMode == MushafScrollMode.horizontal;
        final currentEntries = _pagesMap[_currentPage] ?? const [];
        final currentSurahName = currentEntries.isNotEmpty
            ? 'سورة ${currentEntries.first.surah.cleanName}'
            : '';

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
                          'صفحة ${AppConstants.toArabicDigits(_currentPage)} / ٦٠٤ • ${s.usePrintedMushafImages ? "مصوّر أصلي" : "نص تفاعلي"}',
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
                      tooltip: s.usePrintedMushafImages
                          ? 'تحويل للنص التفاعلي'
                          : 'تحويل لصورة المصحف المطبوع',
                      icon: Icon(
                        s.usePrintedMushafImages
                            ? Icons.auto_stories_rounded
                            : Icons.image_outlined,
                      ),
                      onPressed: () => s
                          .setUsePrintedMushafImages(!s.usePrintedMushafImages),
                    ),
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
                      tooltip: isHorizontal ? 'عرض طولي' : 'تقليب عرضي',
                      icon: Icon(
                        isHorizontal
                            ? Icons.swap_vert_rounded
                            : Icons.swap_horiz_rounded,
                      ),
                      onPressed: _toggleScrollMode,
                    ),
                    IconButton(
                      tooltip: 'الألوان والخط وتحميل الصفحات',
                      icon: const Icon(Icons.palette_outlined),
                      onPressed: _openQuickAppearanceSheet,
                    ),
                    IconButton(
                      tooltip: 'تشغيل القارئ',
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
                                _buildSinglePage(idx + 1, frame, paper),
                          ),
                        )
                      : ListView.builder(
                          controller: _verticalController,
                          itemCount: 604 - _currentPage + 1,
                          itemBuilder: (_, offset) {
                            final pageNumber = _currentPage + offset;
                            return SizedBox(
                              height: MediaQuery.of(context).size.height * 0.86,
                              child: _buildSinglePage(pageNumber, frame, paper),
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

  Widget _buildSinglePage(
    int pageNumber,
    MushafFrameStyle frame,
    MushafPaperStyle paper,
  ) {
    final entries = _pagesMap[pageNumber] ?? const [];
    if (entries.isEmpty) return const SizedBox.shrink();

    final firstEntry = entries.first;
    final juzTitle = ArabicTextUtils.juzTitle(firstEntry.ayah.juz);
    final surahTitle = 'سورة ${firstEntry.surah.cleanName}';

    String? sideLabel;
    final prevEntries = _pagesMap[pageNumber - 1];
    final prevHizb = (prevEntries != null && prevEntries.isNotEmpty)
        ? prevEntries.last.ayah.hizbQuarter
        : 0;
    for (final e in entries) {
      if (e.ayah.hizbQuarter > prevHizb && e.ayah.hizbQuarter > 0) {
        sideLabel = ArabicTextUtils.hizbLabel(e.ayah.hizbQuarter);
        break;
      }
    }

    final useImage = widget.settings.usePrintedMushafImages;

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
          child: useImage
              ? _PrintedMadinahPageImage(
                  pageNumber: pageNumber,
                  paper: paper,
                  frame: frame,
                  fallbackBuilder: () =>
                      _buildInteractiveTextPage(pageNumber, entries, frame, paper),
                )
              : _buildInteractiveTextPage(pageNumber, entries, frame, paper),
        ),
      ),
    );
  }

  Widget _buildInteractiveTextPage(
    int pageNumber,
    List<_PageAyahEntry> entries,
    MushafFrameStyle frame,
    MushafPaperStyle paper,
  ) {
    final sections = <Widget>[];
    final fontSize = widget.settings.quranFontSize;
    final fontFamily = widget.settings.mushafFontFamily;

    int i = 0;
    while (i < entries.length) {
      final currentSurah = entries[i].surah;
      final group = <_PageAyahEntry>[];
      while (i < entries.length &&
          entries[i].surah.number == currentSurah.number) {
        group.add(entries[i]);
        i++;
      }

      if (group.first.ayah.numberInSurah == 1) {
        sections.add(
          MushafSurahBanner(
            surahName: currentSurah.arabicName,
            revelationLabel: currentSurah.revelationLabel,
            ayahCount: currentSurah.ayahCount,
            frame: frame,
            paper: paper,
          ),
        );
        if (currentSurah.number != 1 && currentSurah.number != 9) {
          sections.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: fontSize * 0.96,
                  color: paper.textColor,
                  height: 1.75,
                ),
              ),
            ),
          );
        }
      }

      final spans = <InlineSpan>[];
      for (final item in group) {
        final isBookmarked = widget.settings
            .isBookmarked(item.surah.number, item.ayah.numberInSurah);
        final isHighlighted = _highlightSurah == item.surah.number &&
            _highlightAyah == item.ayah.numberInSurah;
        final bg = isHighlighted
            ? frame.secondary.withValues(alpha: 0.42)
            : isBookmarked
                ? frame.primary.withValues(alpha: 0.16)
                : Colors.transparent;

        spans.add(
          TextSpan(
            text: '${item.ayah.displayText(item.surah.number)} ',
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: fontSize,
              height: pageNumber <= 2 ? 2.15 : 1.95,
              color: paper.textColor,
              backgroundColor: bg,
              decoration:
                  item.ayah.isSajda ? TextDecoration.underline : null,
              decorationColor: frame.dark,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () => _showAyahSheet(item.surah, item.ayah),
          ),
        );
        if (item.ayah.isSajda) {
          spans.add(
            TextSpan(
              text: '۩ ',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: fontSize * 0.85,
                color: frame.dark,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GestureDetector(
              onTap: () => _showAyahSheet(item.surah, item.ayah),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _MushafAyahRosette(
                  number: item.ayah.numberInSurah,
                  frame: frame,
                  paper: paper,
                  size: (fontSize * 0.9).clamp(20, 29),
                ),
              ),
            ),
          ),
        );
        spans.add(const TextSpan(text: ' '));
      }

      sections.add(
        RichText(
          textAlign: pageNumber <= 2 ? TextAlign.center : TextAlign.justify,
          textDirection: TextDirection.rtl,
          text: TextSpan(children: spans),
        ),
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: sections,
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
            icon: Icon(Icons.auto_stories_rounded,
                size: 16, color: paper.isDark ? frame.secondary : frame.dark),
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
    final entries = _pagesMap[_currentPage] ?? const [];
    if (entries.isEmpty) return const SizedBox.shrink();
    final surah = entries.first.surah;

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
                    style: const TextStyle(color: Colors.redAccent, fontSize: 11),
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

/// عارض صورة صفحة المصحف المدني الحقيقية (1260×2038 PNG شفاف) مع تلوين الحبر حسب لون الأرضية
class _PrintedMadinahPageImage extends StatefulWidget {
  final int pageNumber;
  final MushafPaperStyle paper;
  final MushafFrameStyle frame;
  final Widget Function() fallbackBuilder;

  const _PrintedMadinahPageImage({
    required this.pageNumber,
    required this.paper,
    required this.frame,
    required this.fallbackBuilder,
  });

  @override
  State<_PrintedMadinahPageImage> createState() =>
      _PrintedMadinahPageImageState();
}

class _PrintedMadinahPageImageState extends State<_PrintedMadinahPageImage> {
  Uint8List? _bytes;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _PrintedMadinahPageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageNumber != widget.pageNumber) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data =
        await MushafPageCacheService.instance.getPageBytes(widget.pageNumber);
    if (mounted) {
      setState(() {
        _bytes = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: widget.frame.primary),
            const SizedBox(height: 12),
            Text(
              'جاري تجهيز صفحة ${AppConstants.toArabicDigits(widget.pageNumber)} من المصحف المصوّر...',
              style: TextStyle(
                fontSize: 12.5,
                color: widget.paper.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (_bytes == null) {
      // في حالة عدم توفر إنترنت للصفحة لأول مرة، نعرض النص بخط مجمع الملك فهد الرسمي تلقائياً
      return widget.fallbackBuilder();
    }

    return InteractiveViewer(
      minScale: 1.0,
      maxScale: 3.0,
      child: Center(
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(
            widget.paper.textColor,
            BlendMode.srcIn,
          ),
          child: Image.memory(
            _bytes!,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}

class _MushafAyahRosette extends StatelessWidget {
  final int number;
  final MushafFrameStyle frame;
  final MushafPaperStyle paper;
  final double size;

  const _MushafAyahRosette({
    required this.number,
    required this.frame,
    required this.paper,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: paper.isDark
            ? frame.primary.withValues(alpha: 0.28)
            : frame.badgeBg,
        border: Border.all(
          color: paper.isDark ? frame.secondary : frame.dark,
          width: 1.15,
        ),
      ),
      child: Center(
        child: Text(
          AppConstants.toArabicDigits(number),
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: size * (number >= 100 ? 0.31 : 0.38),
            fontWeight: FontWeight.w800,
            color: paper.isDark ? paper.textColor : frame.dark,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}

class _QuickMushafAppearanceSheet extends StatefulWidget {
  final SettingsController settings;

  const _QuickMushafAppearanceSheet({required this.settings});

  @override
  State<_QuickMushafAppearanceSheet> createState() =>
      _QuickMushafAppearanceSheetState();
}

class _QuickMushafAppearanceSheetState
    extends State<_QuickMushafAppearanceSheet> {
  int _cachedCount = 3;
  bool _downloading = false;
  bool _cancelled = false;
  int _dlDone = 0;

  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  Future<void> _refreshCount() async {
    final c = await MushafPageCacheService.instance.countCachedPages();
    if (mounted) setState(() => _cachedCount = c);
  }

  Future<void> _startFullDownload() async {
    setState(() {
      _downloading = true;
      _cancelled = false;
      _dlDone = _cachedCount;
    });
    final total = await MushafPageCacheService.instance.downloadAllPages(
      onProgress: (done, _) {
        if (mounted) setState(() => _dlDone = done);
      },
      isCancelled: () => _cancelled,
    );
    if (mounted) {
      setState(() {
        _downloading = false;
        _cachedCount = total;
      });
    }
  }

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'تخصيص المصحف المطبوع والتحميل أوفلاين',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              MushafMiniPreview(
                frame: s.activeMushafFrame,
                paper: s.activeMushafPaper,
                fontFamily: s.mushafFontFamily,
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'عرض صور المصحف المدني الحقيقية (1260px)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          'الصفحات المحفوظة أوفلاين: ${AppConstants.toArabicDigits(_cachedCount)} من ٦٠٤',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        value: s.usePrintedMushafImages,
                        onChanged: s.setUsePrintedMushafImages,
                      ),
                      if (_downloading) ...[
                        LinearProgressIndicator(value: _dlDone / 604),
                        const SizedBox(height: 6),
                        Text(
                          'جاري تحميل ${AppConstants.toArabicDigits(_dlDone)} / ٦٠٤ صفحة للعمل بدون إنترنت...',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ] else if (_cachedCount < 604)
                        FilledButton.tonalIcon(
                          onPressed: _startFullDownload,
                          icon: const Icon(Icons.download_for_offline_rounded),
                          label: const Text(
                            'تحميل كل صفحات المصحف (٦٠٤) أوفلاين',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
              const Text('خط المصحف (في الوضع النصي والتفسير)',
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
                  OutlinedButton.icon(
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
                    label: const Text('فتح في مستكشف التفسير الكامل'),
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
