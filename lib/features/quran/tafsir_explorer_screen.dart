import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../models/surah_model.dart';

/// قسم تفسير القرآن الكريم المستقل (مقارنة ٧ تفاسير عربية معتمدة)
class TafsirExplorerScreen extends StatefulWidget {
  final SettingsController settings;
  final List<SurahModel>? allSurahs;
  final int initialSurahNumber;
  final int initialAyahNumber;

  const TafsirExplorerScreen({
    super.key,
    required this.settings,
    this.allSurahs,
    this.initialSurahNumber = 1,
    this.initialAyahNumber = 1,
  });

  @override
  State<TafsirExplorerScreen> createState() => _TafsirExplorerScreenState();
}

class _TafsirExplorerScreenState extends State<TafsirExplorerScreen> {
  List<SurahModel> _surahs = [];
  int _surahNumber = 1;
  int _ayahNumber = 1;
  late TafsirEdition _edition;
  String? _tafsirText;
  bool _loadingSurahs = true;
  bool _loadingTafsir = false;

  SurahModel get _currentSurah =>
      _surahs[(_surahNumber - 1).clamp(0, _surahs.length - 1)];

  AyahModel get _currentAyah =>
      _currentSurah.ayahs[(_ayahNumber - 1).clamp(0, _currentSurah.ayahs.length - 1)];

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.initialSurahNumber;
    _ayahNumber = widget.initialAyahNumber;
    _edition = widget.settings.activeTafsir;
    _init();
  }

  Future<void> _init() async {
    final data = widget.allSurahs ??
        await IslamicApiService.instance.loadAllSurahs();
    if (!mounted) return;
    setState(() {
      _surahs = data;
      _surahNumber = _surahNumber.clamp(1, _surahs.length);
      _ayahNumber = _ayahNumber.clamp(1, _currentSurah.ayahCount);
      _loadingSurahs = false;
    });
    await _loadTafsir();
  }

  Future<void> _loadTafsir() async {
    setState(() => _loadingTafsir = true);
    try {
      final text = await IslamicApiService.instance.fetchAyahTafsir(
        edition: _edition,
        surahNumber: _surahNumber,
        ayahNumber: _ayahNumber,
      );
      if (mounted) {
        setState(() {
          _tafsirText = text;
          _loadingTafsir = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _tafsirText = e.toString();
          _loadingTafsir = false;
        });
      }
    }
  }

  void _stepAyah(int delta) {
    final next = _ayahNumber + delta;
    if (next >= 1 && next <= _currentSurah.ayahCount) {
      setState(() => _ayahNumber = next);
      _loadTafsir();
    } else if (delta > 0 && _surahNumber < _surahs.length) {
      setState(() {
        _surahNumber++;
        _ayahNumber = 1;
      });
      _loadTafsir();
    } else if (delta < 0 && _surahNumber > 1) {
      setState(() {
        _surahNumber--;
        _ayahNumber = _currentSurah.ayahCount;
      });
      _loadTafsir();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفسير القرآن الكريم'),
        actions: [
          IconButton(
            tooltip: 'نسخ التفسير',
            icon: const Icon(Icons.copy_rounded),
            onPressed: _tafsirText == null
                ? null
                : () {
                    final ayah = _currentAyah.displayText(_surahNumber);
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            '﴿$ayah﴾\n[سورة ${_currentSurah.cleanName}: $_ayahNumber]\n\n${_edition.name}:\n$_tafsirText',
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نسخ الآية والتفسير')),
                    );
                  },
          ),
          IconButton(
            tooltip: 'مشاركة',
            icon: const Icon(Icons.share_rounded),
            onPressed: _tafsirText == null
                ? null
                : () {
                    final ayah = _currentAyah.displayText(_surahNumber);
                    SharePlus.instance.share(
                      ShareParams(
                        text:
                            '﴿$ayah﴾\n[سورة ${_currentSurah.cleanName}: $_ayahNumber]\n\n${_edition.name} (${_edition.author}):\n$_tafsirText\n\nعبر تطبيق ${AppConstants.appName}',
                      ),
                    );
                  },
          ),
        ],
      ),
      body: _loadingSurahs
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // اختيار السورة والآية
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<int>(
                          initialValue: _surahNumber,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'السورة',
                            filled: true,
                            fillColor: cs.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          items: _surahs
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s.number,
                                  child: Text(
                                    '${AppConstants.toArabicDigits(s.number)}. ${s.cleanName}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _surahNumber = v;
                              _ayahNumber = 1;
                            });
                            _loadTafsir();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          initialValue: _ayahNumber,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'الآية',
                            filled: true,
                            fillColor: cs.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          items: List.generate(
                            _currentSurah.ayahCount,
                            (i) => DropdownMenuItem(
                              value: i + 1,
                              child: Text(
                                'آية ${AppConstants.toArabicDigits(i + 1)}',
                              ),
                            ),
                          ),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _ayahNumber = v);
                            _loadTafsir();
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // شريط كتب التفسير السبعة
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
                        label: Text(
                          ed.isOfflineBundled ? '${ed.name} • أوفلاين' : ed.name,
                        ),
                        selected: selected,
                        selectedColor: cs.primary,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : cs.onSurface,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                        onSelected: (_) {
                          setState(() => _edition = ed);
                          _loadTafsir();
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),

                // المحتوى
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: cs.secondary.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _currentAyah.displayText(_surahNumber),
                              textAlign: TextAlign.center,
                              style: AppTheme.quranStyle(
                                context,
                                size: widget.settings.quranFontSize,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'سورة ${_currentSurah.cleanName} • الآية ${AppConstants.toArabicDigits(_ayahNumber)} • الجزء ${AppConstants.toArabicDigits(_currentAyah.juz)}',
                              style: TextStyle(
                                color: cs.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_stories_rounded,
                                    color: cs.secondary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _edition.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: cs.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                _edition.author,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              const Divider(height: 22),
                              if (_loadingTafsir)
                                const Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else
                                Text(
                                  _tafsirText ?? '',
                                  style: AppTheme.naskhStyle(
                                    context,
                                    size: widget.settings.generalFontSize + 1,
                                    height: 1.95,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // التنقل بين الآيات
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _stepAyah(-1),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: const Text('الآية السابقة'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _stepAyah(1),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('الآية التالية'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
