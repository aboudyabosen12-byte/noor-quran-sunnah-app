import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/islamic_card.dart';
import '../../models/hadith_model.dart';

/// صفحة شرح الحديث الشاملة: النص + الدرجة + التخريج + معاني الكلمات + الشرح المفصل + الفوائد
class HadithDetailScreen extends StatefulWidget {
  final SettingsController settings;
  final HadithDetail? preloadedHadith;
  final String? hadithId;
  final String? fallbackTitle;

  const HadithDetailScreen({
    super.key,
    required this.settings,
    this.preloadedHadith,
    this.hadithId,
    this.fallbackTitle,
  });

  @override
  State<HadithDetailScreen> createState() => _HadithDetailScreenState();
}

class _HadithDetailScreenState extends State<HadithDetailScreen> {
  HadithDetail? _hadith;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.preloadedHadith != null) {
      _hadith = widget.preloadedHadith;
    } else if (widget.hadithId != null) {
      _fetch(widget.hadithId!);
    }
  }

  Future<void> _fetch(String id) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await IslamicApiService.instance.fetchHadithDetail(id);
      if (mounted) {
        setState(() {
          _hadith = detail;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  String _formatForShare(HadithDetail h) {
    final buf = StringBuffer();
    buf.writeln('📖 ${h.title}');
    buf.writeln();
    buf.writeln(h.text);
    buf.writeln();
    buf.writeln('التخريج: ${h.attribution} | الدرجة: ${h.grade}');
    if (h.wordsMeanings.isNotEmpty) {
      buf.writeln('\n📚 معاني الكلمات:');
      for (final w in h.wordsMeanings) {
        buf.writeln('• ${w.word}: ${w.meaning}');
      }
    }
    if (h.explanation.isNotEmpty) {
      buf.writeln('\n💡 الشرح المفصل:\n${h.explanation}');
    }
    if (h.hints.isNotEmpty) {
      buf.writeln('\n✨ الفوائد المستنبطة:');
      for (final hint in h.hints) {
        buf.writeln('- $hint');
      }
    }
    buf.writeln('\nعبر تطبيق ${AppConstants.appName}');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = _hadith;
    final isFav = h != null && widget.settings.favoriteHadithIds.contains(h.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('شرح الحديث ومعانيه'),
        actions: [
          if (h != null) ...[
            IconButton(
              tooltip: 'حفظ في المفضلة',
              icon: Icon(
                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: isFav ? cs.error : null,
              ),
              onPressed: () {
                widget.settings.toggleFavoriteHadith(h.id);
                setState(() {});
              },
            ),
            IconButton(
              tooltip: 'نسخ الحديث وشرحه',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _formatForShare(h)));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ الحديث والشرح ومعاني الكلمات')),
                );
              },
            ),
            IconButton(
              tooltip: 'مشاركة',
              icon: const Icon(Icons.share_rounded),
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(text: _formatForShare(h), subject: h.title),
                );
              },
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => _fetch(widget.hadithId!),
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                )
              : h == null
                  ? const SizedBox.shrink()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                      children: [
                        // بطاقة متن الحديث
                        IslamicHeroCard(
                          palette: widget.settings.palette,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (h.grade.isNotEmpty)
                                    _Badge(
                                      text: h.grade,
                                      bg: cs.secondary,
                                      fg: const Color(0xFF1F1604),
                                    ),
                                  if (h.attribution.isNotEmpty)
                                    _Badge(
                                      text: h.attribution,
                                      bg: Colors.white.withValues(alpha: 0.18),
                                      fg: Colors.white,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                h.text,
                                textAlign: TextAlign.justify,
                                style: AppTheme.naskhStyle(
                                  context,
                                  size: widget.settings.generalFontSize + 4,
                                  height: 1.95,
                                  color: Colors.white,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // قسم معاني الكلمات الغريبة
                        if (h.wordsMeanings.isNotEmpty) ...[
                          _SectionHeader(
                            icon: Icons.translate_rounded,
                            title: 'معاني الكلمات والمفردات',
                            color: cs.secondary,
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                children: h.wordsMeanings.map((wm) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 7),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: cs.secondaryContainer,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            wm.word,
                                            style: TextStyle(
                                              fontFamily: 'Amiri',
                                              fontSize: 16.5,
                                              fontWeight: FontWeight.w700,
                                              color: cs.onSecondaryContainer,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            wm.meaning,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              height: 1.55,
                                              color: cs.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // قسم الشرح المفصل
                        if (h.explanation.isNotEmpty) ...[
                          _SectionHeader(
                            icon: Icons.menu_book_rounded,
                            title: 'الشرح المفصل للحديث',
                            color: cs.primary,
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Text(
                                h.explanation,
                                textAlign: TextAlign.justify,
                                style: AppTheme.naskhStyle(
                                  context,
                                  size: widget.settings.generalFontSize + 1,
                                  height: 1.95,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // قسم الفوائد المستنبطة
                        if (h.hints.isNotEmpty) ...[
                          _SectionHeader(
                            icon: Icons.lightbulb_rounded,
                            title: 'الفوائد والدروس المستنبطة',
                            color: cs.secondary,
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: h.hints.map((hint) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 18,
                                          color: cs.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            hint,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              height: 1.6,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],

                        if (h.reference != null && h.reference!.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            'المراجع: ${h.reference}',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _Badge({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
