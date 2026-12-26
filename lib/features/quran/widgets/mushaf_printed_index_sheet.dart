import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/qcf4_service.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/mushaf_style.dart';
import '../../../core/utils/arabic_text_utils.dart';
import '../../../models/surah_model.dart';
import 'mushaf_frame.dart';

/// فهرس مصحف المدينة الشريف المطبوع الحقيقي (السور ١١٤ | الأجزاء ٣٠ | الأحزاب ٦٠)
/// يعرض خطوط مجمع الملك فهد الرسمية QCF4_QBSML داخل جدول مطبوع مزخرف مطابق للمصحف الورقي
class MushafPrintedIndexSheet extends StatefulWidget {
  final SettingsController settings;
  final List<SurahModel> allSurahs;
  final int currentPage;
  final ValueChanged<int> onSelectPage;

  const MushafPrintedIndexSheet({
    super.key,
    required this.settings,
    required this.allSurahs,
    required this.currentPage,
    required this.onSelectPage,
  });

  static Future<void> show(
    BuildContext context, {
    required SettingsController settings,
    required List<SurahModel> allSurahs,
    required int currentPage,
    required ValueChanged<int> onSelectPage,
  }) {
    final paper = settings.activeMushafPaper;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: paper.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.90,
        child: MushafPrintedIndexSheet(
          settings: settings,
          allSurahs: allSurahs,
          currentPage: currentPage,
          onSelectPage: onSelectPage,
        ),
      ),
    );
  }

  @override
  State<MushafPrintedIndexSheet> createState() =>
      _MushafPrintedIndexSheetState();
}

class _MushafPrintedIndexSheetState extends State<MushafPrintedIndexSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final TextEditingController _pageCtrl = TextEditingController();
  final TextEditingController _filterCtrl = TextEditingController();
  String _query = '';
  bool _qbReady = false;

  late final List<_JuzIndexEntry> _juzEntries;
  late final List<_HizbIndexEntry> _hizbEntries;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _pageCtrl.text = widget.currentPage.toString();
    _qbReady = Qcf4Service.instance.isFontLoaded('QB');
    if (!_qbReady) {
      Qcf4Service.instance.ensureFontLoaded('QB').then((_) {
        if (mounted) setState(() => _qbReady = true);
      });
    }
    _juzEntries = _buildJuzEntries(widget.allSurahs);
    _hizbEntries = _buildHizbEntries(widget.allSurahs);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _pageCtrl.dispose();
    _filterCtrl.dispose();
    super.dispose();
  }

  static List<_JuzIndexEntry> _buildJuzEntries(List<SurahModel> surahs) {
    final map = <int, _JuzIndexEntry>{};
    for (final s in surahs) {
      for (final a in s.ayahs) {
        map.putIfAbsent(
          a.juz,
          () => _JuzIndexEntry(
            juz: a.juz,
            surahName: s.cleanName,
            ayahNumber: a.numberInSurah,
            page: a.page,
          ),
        );
      }
    }
    final list = map.values.toList()..sort((a, b) => a.juz.compareTo(b.juz));
    return list;
  }

  static List<_HizbIndexEntry> _buildHizbEntries(List<SurahModel> surahs) {
    final map = <int, _HizbIndexEntry>{};
    for (final s in surahs) {
      for (final a in s.ayahs) {
        final hizb = ((a.hizbQuarter - 1) ~/ 4) + 1;
        map.putIfAbsent(
          hizb,
          () => _HizbIndexEntry(
            hizb: hizb,
            juz: a.juz,
            surahName: s.cleanName,
            ayahNumber: a.numberInSurah,
            page: a.page,
          ),
        );
      }
    }
    final list = map.values.toList()..sort((a, b) => a.hizb.compareTo(b.hizb));
    return list;
  }

  List<SurahModel> get _filteredSurahs {
    final q = _query.trim();
    if (q.isEmpty) return widget.allSurahs;
    final normQ = ArabicTextUtils.normalize(q);
    return widget.allSurahs.where((s) {
      return ArabicTextUtils.normalize(s.cleanName).contains(normQ) ||
          s.englishName.toLowerCase().contains(q.toLowerCase()) ||
          s.number.toString() == q;
    }).toList();
  }

  void _pickPage(int page) {
    final target = page.clamp(1, 604);
    Navigator.of(context).pop();
    widget.onSelectPage(target);
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.settings.activeMushafFrame;
    final paper = widget.settings.activeMushafPaper;
    final accentInk = paper.isDark ? frame.secondary : frame.dark;
    final lineColor = frame.dark.withValues(alpha: paper.isDark ? 0.55 : 0.72);
    final headerBg =
        paper.isDark ? frame.primary.withValues(alpha: 0.42) : frame.primary;
    final altBg = paper.isDark
        ? Colors.white.withValues(alpha: 0.04)
        : frame.primary.withValues(alpha: 0.065);
    final highlightBg = frame.primary.withValues(alpha: paper.isDark ? 0.25 : 0.16);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: paper.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // مقبض السحب العلوي
              Container(
                width: 46,
                height: 4.5,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(
                  color: frame.primary.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              // عنوان الفهرس المطبوع المزخرف + زر الإغلاق
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'إغلاق',
                      icon: Icon(Icons.close_rounded, color: paper.textColor),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: MushafSurahBanner(
                        surahName: 'فِهْرِسُ الْمُصْحَفِ الشَّرِيفِ',
                        frame: frame,
                        paper: paper,
                        height: 36,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
              // شريط الانتقال المباشر برقم الصفحة بأسلوب المصحف
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pageCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: paper.textColor,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          prefixIcon: Icon(
                            Icons.menu_book_rounded,
                            size: 18,
                            color: frame.primary,
                          ),
                          hintText: 'رقم الصفحة (١ - ٦٠٤)',
                          hintStyle: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: paper.mutedText,
                          ),
                          filled: true,
                          fillColor: altBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: lineColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: frame.primary.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                        onSubmitted: (val) {
                          final p = int.tryParse(val.trim());
                          if (p != null && p >= 1 && p <= 604) {
                            _pickPage(p);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: frame.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        final p = int.tryParse(_pageCtrl.text.trim());
                        if (p != null && p >= 1 && p <= 604) {
                          _pickPage(p);
                        }
                      },
                      child: const Text(
                        'فتح الصفحة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // تبويبات الفهرس الأصيل
              TabBar(
                controller: _tabs,
                labelColor: accentInk,
                unselectedLabelColor: paper.mutedText,
                indicatorColor: frame.primary,
                indicatorWeight: 2.8,
                labelStyle: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
                tabs: const [
                  Tab(text: 'السُّوَر (١١٤)'),
                  Tab(text: 'الأَجْزَاء (٣٠)'),
                  Tab(text: 'الأَحْزَاب (٦٠)'),
                ],
              ),
              // محتوى الجدول داخل إطار المصحف الإسلامي المسنن
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
                  child: MushafOrnateFrame(
                    frame: frame,
                    paper: paper,
                    juzTitle: 'فِهْرِسُ الْمُصْحَفِ',
                    surahTitle: 'طبعة المدينة المنورة',
                    pageNumber: widget.currentPage,
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _buildSurahTable(
                          frame,
                          paper,
                          headerBg,
                          altBg,
                          highlightBg,
                          lineColor,
                          accentInk,
                        ),
                        _buildJuzTable(
                          frame,
                          paper,
                          headerBg,
                          altBg,
                          highlightBg,
                          lineColor,
                          accentInk,
                        ),
                        _buildHizbTable(
                          frame,
                          paper,
                          headerBg,
                          altBg,
                          highlightBg,
                          lineColor,
                          accentInk,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSurahTable(
    MushafFrameStyle frame,
    MushafPaperStyle paper,
    Color headerBg,
    Color altBg,
    Color highlightBg,
    Color lineColor,
    Color accentInk,
  ) {
    final list = _filteredSurahs;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: TextField(
            controller: _filterCtrl,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: paper.textColor, fontSize: 12.5),
            decoration: InputDecoration(
              hintText: 'تصفية باسم السورة أو رقمها...',
              hintStyle: TextStyle(color: paper.mutedText, fontSize: 11.5),
              prefixIcon:
                  Icon(Icons.search_rounded, size: 17, color: frame.primary),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 16),
                      onPressed: () {
                        _filterCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 7),
              filled: true,
              fillColor: altBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: lineColor.withValues(alpha: 0.45)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: lineColor.withValues(alpha: 0.45)),
              ),
            ),
          ),
        ),
        // ترويسة الجدول المطبوع بحدود عمودية حقيقية
        _RuledHeaderRow(
          background: headerBg,
          borderColor: lineColor,
          cells: const [
            _HeaderCell('م', width: 34),
            _HeaderCell('اسم السورة', flex: 5, align: TextAlign.right),
            _HeaderCell('نزولها', width: 52),
            _HeaderCell('آياتها', width: 44),
            _HeaderCell('ص', width: 42),
          ],
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: lineColor, width: 1),
                right: BorderSide(color: lineColor, width: 1),
                bottom: BorderSide(color: lineColor, width: 1),
              ),
            ),
            child: ListView.builder(
              itemCount: list.length,
              itemExtent: 42,
              itemBuilder: (_, idx) {
                final surah = list[idx];
                final endPage = surah.number < widget.allSurahs.length
                    ? widget.allSurahs[surah.number].startPage
                    : 605;
                final isCurrent = widget.currentPage >= surah.startPage &&
                    widget.currentPage < endPage;
                final rowBg = isCurrent
                    ? highlightBg
                    : (idx.isEven ? Colors.transparent : altBg);

                return InkWell(
                  onTap: () => _pickPage(surah.startPage),
                  child: Container(
                    decoration: BoxDecoration(
                      color: rowBg,
                      border: Border(
                        bottom: BorderSide(
                          color: lineColor.withValues(alpha: 0.35),
                          width: 0.7,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        _RuledCell(
                          width: 34,
                          borderColor: lineColor,
                          child: Text(
                            AppConstants.toArabicDigits(surah.number),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: accentInk,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 5,
                          child: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: lineColor.withValues(alpha: 0.35),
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
                                      height: 1.2,
                                    ),
                                  ),
                          ),
                        ),
                        _RuledCell(
                          width: 52,
                          borderColor: lineColor,
                          child: Text(
                            surah.revelationLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: paper.mutedText,
                            ),
                          ),
                        ),
                        _RuledCell(
                          width: 44,
                          borderColor: lineColor,
                          child: Text(
                            AppConstants.toArabicDigits(surah.ayahCount),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: paper.textColor,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 42,
                          child: Text(
                            AppConstants.toArabicDigits(surah.startPage),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: accentInk,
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
    );
  }

  Widget _buildJuzTable(
    MushafFrameStyle frame,
    MushafPaperStyle paper,
    Color headerBg,
    Color altBg,
    Color highlightBg,
    Color lineColor,
    Color accentInk,
  ) {
    return Column(
      children: [
        _RuledHeaderRow(
          background: headerBg,
          borderColor: lineColor,
          cells: const [
            _HeaderCell('رقم', width: 38),
            _HeaderCell('الجزء', flex: 4, align: TextAlign.right),
            _HeaderCell('بداية السورة', flex: 3, align: TextAlign.center),
            _HeaderCell('آية', width: 40),
            _HeaderCell('ص', width: 42),
          ],
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: lineColor, width: 1),
                right: BorderSide(color: lineColor, width: 1),
                bottom: BorderSide(color: lineColor, width: 1),
              ),
            ),
            child: ListView.builder(
              itemCount: _juzEntries.length,
              itemExtent: 42,
              itemBuilder: (_, idx) {
                final e = _juzEntries[idx];
                final nextPage = idx + 1 < _juzEntries.length
                    ? _juzEntries[idx + 1].page
                    : 605;
                final isCurrent = widget.currentPage >= e.page &&
                    widget.currentPage < nextPage;
                final rowBg = isCurrent
                    ? highlightBg
                    : (idx.isEven ? Colors.transparent : altBg);

                return InkWell(
                  onTap: () => _pickPage(e.page),
                  child: Container(
                    decoration: BoxDecoration(
                      color: rowBg,
                      border: Border(
                        bottom: BorderSide(
                          color: lineColor.withValues(alpha: 0.35),
                          width: 0.7,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        _RuledCell(
                          width: 38,
                          borderColor: lineColor,
                          child: Text(
                            AppConstants.toArabicDigits(e.juz),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: accentInk,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: lineColor.withValues(alpha: 0.35),
                                  width: 0.7,
                                ),
                              ),
                            ),
                            child: Text(
                              ArabicTextUtils.juzTitle(e.juz),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 15,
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
                                  color: lineColor.withValues(alpha: 0.35),
                                  width: 0.7,
                                ),
                              ),
                            ),
                            child: Text(
                              e.surahName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'AmiriQuran',
                                fontSize: 14.5,
                                color: paper.textColor,
                              ),
                            ),
                          ),
                        ),
                        _RuledCell(
                          width: 40,
                          borderColor: lineColor,
                          child: Text(
                            AppConstants.toArabicDigits(e.ayahNumber),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: paper.mutedText,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 42,
                          child: Text(
                            AppConstants.toArabicDigits(e.page),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: accentInk,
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
    );
  }

  Widget _buildHizbTable(
    MushafFrameStyle frame,
    MushafPaperStyle paper,
    Color headerBg,
    Color altBg,
    Color highlightBg,
    Color lineColor,
    Color accentInk,
  ) {
    return Column(
      children: [
        _RuledHeaderRow(
          background: headerBg,
          borderColor: lineColor,
          cells: const [
            _HeaderCell('الحزب', width: 58),
            _HeaderCell('الجزء', width: 46),
            _HeaderCell('بداية السورة', flex: 4, align: TextAlign.right),
            _HeaderCell('آية', width: 40),
            _HeaderCell('ص', width: 42),
          ],
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: lineColor, width: 1),
                right: BorderSide(color: lineColor, width: 1),
                bottom: BorderSide(color: lineColor, width: 1),
              ),
            ),
            child: ListView.builder(
              itemCount: _hizbEntries.length,
              itemExtent: 40,
              itemBuilder: (_, idx) {
                final e = _hizbEntries[idx];
                final nextPage = idx + 1 < _hizbEntries.length
                    ? _hizbEntries[idx + 1].page
                    : 605;
                final isCurrent = widget.currentPage >= e.page &&
                    widget.currentPage < nextPage;
                final rowBg = isCurrent
                    ? highlightBg
                    : (idx.isEven ? Colors.transparent : altBg);

                return InkWell(
                  onTap: () => _pickPage(e.page),
                  child: Container(
                    decoration: BoxDecoration(
                      color: rowBg,
                      border: Border(
                        bottom: BorderSide(
                          color: lineColor.withValues(alpha: 0.35),
                          width: 0.7,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        _RuledCell(
                          width: 58,
                          borderColor: lineColor,
                          child: Text(
                            'الحزب ${AppConstants.toArabicDigits(e.hizb)}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: accentInk,
                            ),
                          ),
                        ),
                        _RuledCell(
                          width: 46,
                          borderColor: lineColor,
                          child: Text(
                            AppConstants.toArabicDigits(e.juz),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: paper.mutedText,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: lineColor.withValues(alpha: 0.35),
                                  width: 0.7,
                                ),
                              ),
                            ),
                            child: Text(
                              e.surahName,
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
                        _RuledCell(
                          width: 40,
                          borderColor: lineColor,
                          child: Text(
                            AppConstants.toArabicDigits(e.ayahNumber),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: paper.mutedText,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 42,
                          child: Text(
                            AppConstants.toArabicDigits(e.page),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: accentInk,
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
    );
  }
}

class _JuzIndexEntry {
  final int juz;
  final String surahName;
  final int ayahNumber;
  final int page;

  const _JuzIndexEntry({
    required this.juz,
    required this.surahName,
    required this.ayahNumber,
    required this.page,
  });
}

class _HizbIndexEntry {
  final int hizb;
  final int juz;
  final String surahName;
  final int ayahNumber;
  final int page;

  const _HizbIndexEntry({
    required this.hizb,
    required this.juz,
    required this.surahName,
    required this.ayahNumber,
    required this.page,
  });
}

class _HeaderCell {
  final String text;
  final double? width;
  final int? flex;
  final TextAlign align;

  const _HeaderCell(
    this.text, {
    this.width,
    this.flex,
    this.align = TextAlign.center,
  });
}

class _RuledHeaderRow extends StatelessWidget {
  final Color background;
  final Color borderColor;
  final List<_HeaderCell> cells;

  const _RuledHeaderRow({
    required this.background,
    required this.borderColor,
    required this.cells,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            _buildCell(cells[i], isLast: i == cells.length - 1),
        ],
      ),
    );
  }

  Widget _buildCell(_HeaderCell c, {required bool isLast}) {
    final child = Container(
      alignment: c.align == TextAlign.right
          ? Alignment.centerRight
          : Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: c.align == TextAlign.right ? 8 : 2),
      decoration: isLast
          ? null
          : const BoxDecoration(
              border: Border(
                left: BorderSide(color: Colors.white24, width: 0.8),
              ),
            ),
      child: Text(
        c.text,
        textAlign: c.align,
        maxLines: 1,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
    if (c.flex != null) return Expanded(flex: c.flex!, child: child);
    return SizedBox(width: c.width, child: child);
  }
}

class _RuledCell extends StatelessWidget {
  final double width;
  final Color borderColor;
  final Widget child;

  const _RuledCell({
    required this.width,
    required this.borderColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: borderColor.withValues(alpha: 0.35), width: 0.7),
        ),
      ),
      child: child,
    );
  }
}
