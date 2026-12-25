import 'package:flutter/gestures.dart';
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
import '../../../models/surah_model.dart';
import 'quran_search_screen.dart';
import 'tafsir_explorer_screen.dart';
import 'widgets/mushaf_frame.dart';

class _PageAyahEntry {
  final SurahModel surah;
  final AyahModel ayah;

  const _PageAyahEntry({required this.surah, required this.ayah});
}

/// قارئ المصحف الشريف المصوّر (604 صفحات مطابقة للمصحف المطبوع تماماً)
/// يدعم التقليب العرضي بالتاتش (من اليمين لليسار) والطولي وتخصيص البرواز والأرضية
class MushafPageReaderScreen extends StatefulWidget {
  final SettingsController settings;
  final List<SurahModel> allSurahs;
  final int initialPage; // 1..604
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
        _pagesMap.putIfAbsent(a.page, () => []).add(_PageAyahEntry(surah: s, ayah: a));
      }
    }
    _currentPage = widget.initialPage.clamp(1, 604);
    _highlightSurah = widget.highlightSurahNumber;
    _highlightAyah = widget.highlightAyahNumber;
    _pageController = PageController(initialPage: _currentPage - 1);
    _verticalController = ScrollController();

    _persistCurrentPage(_currentPage);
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

  void _jumpToPage(int page) {
    final target = page.clamp(1, 604);
    setState(() => _currentPage = target);
    _persistCurrentPage(target);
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
                          fontFamily: 'Amiri',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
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
                          'صفحة ${AppConstants.toArabicDigits(_currentPage)} من ٦٠٤ • ${isHorizontal ? "عرضي ←" : "طولي ↓"}',
                          style: TextStyle(
                            fontSize: 10.5,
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
                      tooltip: 'ألوان البرواز والأرضية والخط',
                      icon: const Icon(Icons.palette_outlined),
                      onPressed: _openQuickAppearanceSheet,
                    ),
                    IconButton(
                      tooltip: 'تشغيل التلاوة الصوتية',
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
                      // اتجاه RTL يضمن التقليب بالتاتش من اليمين إلى الشمال تماماً كالمصحف الورقي!
                      ? Directionality(
                          textDirection: TextDirection.rtl,
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: 604,
                            onPageChanged: (index) {
                              final p = index + 1;
                              setState(() => _currentPage = p);
                              _persistCurrentPage(p);
                            },
                            itemBuilder: (_, idx) =>
                                _buildSinglePrintedPage(idx + 1, frame, paper),
                          ),
                        )
                      : ListView.builder(
                          controller: _verticalController,
                          itemCount: 604 - _currentPage + 1,
                          itemBuilder: (_, offset) {
                            final pageNumber = _currentPage + offset;
                            return SizedBox(
                              height: MediaQuery.of(context).size.height * 0.84,
                              child: _buildSinglePrintedPage(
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
                if (_showChrome)
                  _buildBottomBar(paper, frame, isHorizontal),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSinglePrintedPage(
    int pageNumber,
    MushafFrameStyle frame,
    MushafPaperStyle paper,
  ) {
    final entries = _pagesMap[pageNumber] ?? const [];
    if (entries.isEmpty) return const SizedBox.shrink();

    final firstEntry = entries.first;
    final juzTitle = ArabicTextUtils.juzTitle(firstEntry.ayah.juz);
    final surahTitle = 'سورة ${firstEntry.surah.cleanName}';

    // التحقق هل يبدأ ربع حزب جديد في هذه الصفحة
    String? sideLabel;
    final prevEntries = _pagesMap[pageNumber - 1];
    final prevHizb =
        (prevEntries != null && prevEntries.isNotEmpty) ? prevEntries.last.ayah.hizbQuarter : 0;
    for (final e in entries) {
      if (e.ayah.hizbQuarter > prevHizb && e.ayah.hizbQuarter > 0) {
        sideLabel = ArabicTextUtils.hizbLabel(e.ayah.hizbQuarter);
        break;
      }
    }

    // تجميع الآيات حسب السورة داخل نفس الصفحة (مثل صفحة 293: نهاية الإسراء ثم بداية الكهف!)
    final sections = <Widget>[];
    final fontSize = widget.settings.quranFontSize;
    final fontFamily = widget.settings.mushafFontFamily;

    int i = 0;
    while (i < entries.length) {
      final currentSurah = entries[i].surah;
      final group = <_PageAyahEntry>[];
      while (i < entries.length && entries[i].surah.number == currentSurah.number) {
        group.add(entries[i]);
        i++;
      }

      // ترويسة السورة والبسملة عند بداية سورة جديدة في الصفحة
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

      // بناء نص الآيات متصلاً كصفحة المصحف المطبوع تماماً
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
              height: pageNumber <= 2 ? 2.25 : 1.98,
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
                  size: (fontSize * 0.92).clamp(21, 30),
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

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => setState(() => _showChrome = !_showChrome),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        child: MushafOrnateFrame(
          frame: frame,
          paper: paper,
          juzTitle: juzTitle,
          surahTitle: surahTitle,
          pageNumber: pageNumber,
          sideLabel: sideLabel,
          onHeaderTap: _openJumpSheet,
          onPageTap: _openJumpSheet,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: sections,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    MushafPaperStyle paper,
    MushafFrameStyle frame,
    bool isHorizontal,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: paper.background,
        border: Border(top: BorderSide(color: frame.primary.withValues(alpha: 0.25))),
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
              onChanged: (v) {
                setState(() => _currentPage = v.round());
              },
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
            onPressed: () {
              widget.settings.updateKhatmahPage(_currentPage);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'تم حفظ تقدم الختمة عند صفحة ${AppConstants.toArabicDigits(_currentPage)}',
                  ),
                ),
              );
            },
            icon: Icon(Icons.check_circle_outline_rounded,
                size: 16, color: frame.dark),
            label: Text(
              'ختمة',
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
        final isThis = audio.currentSurah == surah.number;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: frame.primary.withValues(alpha: paper.isDark ? 0.22 : 0.10),
            border: Border(top: BorderSide(color: frame.primary.withValues(alpha: 0.3))),
          ),
          child: Row(
            children: [
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: frame.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => audio.playSurah(
                  surahNumber: surah.number,
                  surahName: surah.cleanName,
                  reciterId: widget.settings.defaultReciterId,
                ),
                icon: audio.isLoading && isThis
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        isThis && audio.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تلاوة سورة ${surah.cleanName}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: paper.textColor,
                      ),
                    ),
                    Text(
                      widget.settings.activeReciter.name,
                      style: TextStyle(fontSize: 11.5, color: paper.mutedText),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: paper.mutedText),
                onPressed: () => setState(() => _showAudioBar = false),
              ),
            ],
          ),
        );
      },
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
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              MushafMiniPreview(
                frame: s.activeMushafFrame,
                paper: s.activeMushafPaper,
                fontFamily: s.mushafFontFamily,
              ),
              const SizedBox(height: 14),
              const Text('اتجاه التقليب', style: TextStyle(fontWeight: FontWeight.w800)),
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
              const SizedBox(height: 14),
              const Text('لون البرواز الزخرفي', style: TextStyle(fontWeight: FontWeight.w800)),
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
              const SizedBox(height: 14),
              const Text('لون أرضية الصفحة', style: TextStyle(fontWeight: FontWeight.w800)),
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
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('حجم خط الآيات', style: TextStyle(fontWeight: FontWeight.w800)),
                  Text(AppConstants.toArabicDigits(s.quranFontSize.round())),
                ],
              ),
              Slider(
                value: s.quranFontSize,
                min: 17,
                max: 38,
                divisions: 21,
                onChanged: s.setQuranFontSize,
              ),
              const Text('نوع خط المصحف', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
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
                          style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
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
                      border: Border.all(color: cs.secondary.withValues(alpha: 0.4)),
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
