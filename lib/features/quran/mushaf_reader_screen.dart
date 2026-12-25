import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ayah_badge.dart';
import '../../core/widgets/islamic_card.dart';
import '../../models/surah_model.dart';
import 'tafsir_explorer_screen.dart';

class MushafReaderScreen extends StatefulWidget {
  final SettingsController settings;
  final List<SurahModel> allSurahs;
  final int initialSurahIndex;
  final int initialAyah;

  const MushafReaderScreen({
    super.key,
    required this.settings,
    required this.allSurahs,
    required this.initialSurahIndex,
    this.initialAyah = 1,
  });

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  late int _surahIndex;
  bool _mushafFlowMode = true;
  final ScrollController _scrollCtrl = ScrollController();

  SurahModel get _surah => widget.allSurahs[_surahIndex];

  @override
  void initState() {
    super.initState();
    _surahIndex = widget.initialSurahIndex.clamp(0, widget.allSurahs.length - 1);
    widget.settings.saveLastRead(
      _surah.number,
      _surah.cleanName,
      widget.initialAyah,
    );
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _changeSurah(int newIndex) {
    if (newIndex < 0 || newIndex >= widget.allSurahs.length) return;
    setState(() => _surahIndex = newIndex);
    widget.settings.saveLastRead(_surah.number, _surah.cleanName, 1);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.jumpTo(0);
    }
  }

  void _showAyahSheet(AyahModel ayah) {
    widget.settings.saveLastRead(
      _surah.number,
      _surah.cleanName,
      ayah.numberInSurah,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AyahTafsirSheet(
        settings: widget.settings,
        surah: _surah,
        ayah: ayah,
        allSurahs: widget.allSurahs,
      ),
    );
  }

  void _pickReciter() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: AppConstants.reciters.length,
        itemBuilder: (_, idx) {
          final r = AppConstants.reciters[idx];
          final selected = r.id == widget.settings.defaultReciterId;
          return ListTile(
            leading: Icon(
              selected ? Icons.check_circle_rounded : Icons.record_voice_over_rounded,
              color: selected ? Theme.of(ctx).colorScheme.primary : null,
            ),
            title: Text(
              r.name,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            subtitle: Text(r.style),
            onTap: () {
              widget.settings.setReciter(r.id);
              Navigator.pop(ctx);
              QuranAudioService.instance.playSurah(
                surahNumber: _surah.number,
                surahName: _surah.cleanName,
                reciterId: r.id,
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.settings;

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${_surah.cleanName}'),
        actions: [
          IconButton(
            tooltip: _mushafFlowMode ? 'عرض آية بآية' : 'عرض المصحف المتصل',
            icon: Icon(
              _mushafFlowMode
                  ? Icons.view_agenda_rounded
                  : Icons.menu_book_rounded,
            ),
            onPressed: () => setState(() => _mushafFlowMode = !_mushafFlowMode),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase_rounded),
            onPressed: () => s.setQuranFontSize(s.quranFontSize + 2),
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease_rounded),
            onPressed: () => s.setQuranFontSize(s.quranFontSize - 2),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                _buildSurahHeader(cs),
                const SizedBox(height: 16),
                if (_mushafFlowMode)
                  _buildMushafFlowCard(cs)
                else
                  ..._surah.ayahs.map((a) => _buildAyahCard(a, cs)),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _surahIndex > 0
                            ? () => _changeSurah(_surahIndex - 1)
                            : null,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('السورة السابقة'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _surahIndex < widget.allSurahs.length - 1
                            ? () => _changeSurah(_surahIndex + 1)
                            : null,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('السورة التالية'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _buildAudioBar(cs),
        ],
      ),
    );
  }

  Widget _buildSurahHeader(ColorScheme cs) {
    return IslamicHeroCard(
      palette: widget.settings.palette,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        children: [
          Text(
            _surah.arabicName,
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontSize: 29,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_surah.revelationLabel} • ${AppConstants.toArabicDigits(_surah.ayahCount)} آية • الجزء ${AppConstants.toArabicDigits(_surah.startJuz)} • صفحة ${AppConstants.toArabicDigits(_surah.startPage)}',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              color: cs.secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_surah.number != 1 && _surah.number != 9) ...[
            const SizedBox(height: 12),
            Container(
              height: 1,
              width: 140,
              color: Colors.white.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 10),
            const Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: 26,
                color: Colors.white,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'اضغط على أي آية لعرض تفسيرها الميسر و٧ تفاسير معتمدة أو حفظها',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMushafFlowCard(ColorScheme cs) {
    final fontSize = widget.settings.quranFontSize;
    final spans = <InlineSpan>[];

    for (final ayah in _surah.ayahs) {
      final isBookmarked =
          widget.settings.isBookmarked(_surah.number, ayah.numberInSurah);
      spans.add(
        TextSpan(
          text: '${ayah.displayText(_surah.number)} ',
          style: TextStyle(
            fontFamily: 'ScheherazadeNew',
            fontSize: fontSize,
            height: 2.25,
            color: cs.onSurface,
            backgroundColor: isBookmarked
                ? cs.secondary.withValues(alpha: 0.18)
                : Colors.transparent,
          ),
          recognizer: TapGestureRecognizer()..onTap = () => _showAyahSheet(ayah),
        ),
      );
      spans.add(
        TextSpan(
          text: '﴿${AppConstants.toArabicDigits(ayah.numberInSurah)}﴾ ',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: fontSize * 0.78,
            color: cs.secondary,
            fontWeight: FontWeight.w700,
          ),
          recognizer: TapGestureRecognizer()..onTap = () => _showAyahSheet(ayah),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: cs.secondary.withValues(alpha: 0.55),
          width: 1.5,
        ),
      ),
      child: RichText(
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        text: TextSpan(children: spans),
      ),
    );
  }

  Widget _buildAyahCard(AyahModel ayah, ColorScheme cs) {
    final isBookmarked =
        widget.settings.isBookmarked(_surah.number, ayah.numberInSurah);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showAyahSheet(ayah),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    StarNumberBadge(number: ayah.numberInSurah, size: 36),
                    const Spacer(),
                    IconButton(
                      tooltip: 'حفظ الآية',
                      icon: Icon(
                        isBookmarked
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_outline_rounded,
                        color: isBookmarked ? cs.secondary : cs.onSurfaceVariant,
                      ),
                      onPressed: () {
                        widget.settings.toggleBookmark(
                          surahNumber: _surah.number,
                          surahName: _surah.cleanName,
                          ayahNumber: ayah.numberInSurah,
                          ayahPreview: ayah.displayText(_surah.number),
                        );
                        setState(() {});
                      },
                    ),
                    IconButton(
                      tooltip: 'عرض التفسير',
                      icon: Icon(Icons.menu_book_rounded, color: cs.primary),
                      onPressed: () => _showAyahSheet(ayah),
                    ),
                    IconButton(
                      tooltip: 'مشاركة',
                      icon: const Icon(Icons.share_rounded, size: 20),
                      onPressed: () {
                        SharePlus.instance.share(
                          ShareParams(
                            text:
                                '﴿${ayah.displayText(_surah.number)}﴾\n[سورة ${_surah.cleanName}: ${ayah.numberInSurah}]\n\nعبر تطبيق ${AppConstants.appName}',
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  ayah.displayText(_surah.number),
                  textAlign: TextAlign.right,
                  style: AppTheme.quranStyle(
                    context,
                    size: widget.settings.quranFontSize,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAudioBar(ColorScheme cs) {
    return ListenableBuilder(
      listenable: QuranAudioService.instance,
      builder: (context, _) {
        final audio = QuranAudioService.instance;
        final isThisSurah = audio.currentSurah == _surah.number;
        final progress = (audio.duration.inMilliseconds > 0 && isThisSurah)
            ? (audio.position.inMilliseconds / audio.duration.inMilliseconds)
                .clamp(0.0, 1.0)
            : 0.0;

        return Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outline)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (audio.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      audio.error!,
                      style: TextStyle(color: cs.error, fontSize: 11.5),
                    ),
                  ),
                Row(
                  children: [
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => audio.playSurah(
                        surahNumber: _surah.number,
                        surahName: _surah.cleanName,
                        reciterId: widget.settings.defaultReciterId,
                      ),
                      icon: audio.isLoading && isThisSurah
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              isThisSurah && audio.isPlaying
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
                            widget.settings.activeReciter.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 12,
                              ),
                            ),
                            child: Slider(
                              value: progress,
                              activeColor: cs.secondary,
                              onChanged: isThisSurah &&
                                      audio.duration.inMilliseconds > 0
                                  ? (v) {
                                      audio.seek(
                                        Duration(
                                          milliseconds: (v *
                                                  audio.duration.inMilliseconds)
                                              .round(),
                                        ),
                                      );
                                    }
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _pickReciter,
                      child: const Text('تغيير القارئ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AyahTafsirSheet extends StatefulWidget {
  final SettingsController settings;
  final SurahModel surah;
  final AyahModel ayah;
  final List<SurahModel> allSurahs;

  const _AyahTafsirSheet({
    required this.settings,
    required this.surah,
    required this.ayah,
    required this.allSurahs,
  });

  @override
  State<_AyahTafsirSheet> createState() => _AyahTafsirSheetState();
}

class _AyahTafsirSheetState extends State<_AyahTafsirSheet> {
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
      builder: (_, scrollCtrl) {
        return Container(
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
                      child: Text(
                        'سورة ${widget.surah.cleanName} • الآية ${AppConstants.toArabicDigits(widget.ayah.numberInSurah)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16.5,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'حفظ',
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
        );
      },
    );
  }
}
