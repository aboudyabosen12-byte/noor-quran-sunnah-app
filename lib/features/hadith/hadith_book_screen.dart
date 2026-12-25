import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ayah_badge.dart';
import '../../models/hadith_model.dart';

/// قارئ دواوين السنة الكاملة (البخاري، مسلم، أبو داود، الترمذي، النسائي، ابن ماجه، مالك، النووية، القدسية)
class HadithBookScreen extends StatefulWidget {
  final SettingsController settings;
  final HadithBookInfo book;

  const HadithBookScreen({
    super.key,
    required this.settings,
    required this.book,
  });

  @override
  State<HadithBookScreen> createState() => _HadithBookScreenState();
}

class _HadithBookScreenState extends State<HadithBookScreen> {
  List<BookHadith> _all = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  int _displayLimit = 40;

  @override
  void initState() {
    super.initState();
    _loadBook();
  }

  Future<void> _loadBook() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await IslamicApiService.instance.fetchHadithBook(widget.book);
      if (mounted) {
        setState(() {
          _all = list;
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

  List<BookHadith> get _filtered {
    if (_query.trim().isEmpty) return _all;
    final q = _query.trim();
    return _all.where((h) {
      return h.number.toString() == q || h.text.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtered = _filtered;
    final shownCount = _displayLimit.clamp(0, filtered.length);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.name),
      ),
      body: _loading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      widget.book.isOfflineBundled
                          ? 'جاري فتح ${widget.book.name}...'
                          : 'جاري تحميل ${widget.book.name} وحفظه للعمل بدون إنترنت لاحقاً...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            )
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
                          onPressed: _loadBook,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: TextField(
                        onChanged: (v) => setState(() {
                          _query = v;
                          _displayLimit = 40;
                        }),
                        decoration: InputDecoration(
                          hintText:
                              'ابحث بنص الحديث أو رقمه (${AppConstants.toArabicDigits(_all.length)} حديث)...',
                          prefixIcon: const Icon(Icons.search_rounded),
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
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount:
                            shownCount + (shownCount < filtered.length ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          if (idx == shownCount) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: FilledButton.tonalIcon(
                                  onPressed: () => setState(
                                    () => _displayLimit += 40,
                                  ),
                                  icon: const Icon(Icons.expand_more_rounded),
                                  label: Text(
                                    'عرض المزيد (${AppConstants.toArabicDigits(filtered.length - shownCount)} متبقٍ)',
                                  ),
                                ),
                              ),
                            );
                          }

                          final h = filtered[idx];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      StarNumberBadge(
                                        number: h.number,
                                        size: 38,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          '${widget.book.name} • حديث ${AppConstants.toArabicDigits(h.number)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: cs.primary,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'نسخ',
                                        icon: const Icon(Icons.copy_rounded, size: 19),
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text:
                                                  '${h.text}\n[${widget.book.name}: ${h.number}]',
                                            ),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text('تم نسخ الحديث'),
                                            ),
                                          );
                                        },
                                      ),
                                      IconButton(
                                        tooltip: 'مشاركة',
                                        icon: const Icon(Icons.share_rounded, size: 19),
                                        onPressed: () {
                                          SharePlus.instance.share(
                                            ShareParams(
                                              text:
                                                  '${h.text}\n[${widget.book.name}: ${h.number}]\n\nعبر تطبيق ${AppConstants.appName}',
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    h.text,
                                    textAlign: TextAlign.justify,
                                    style: AppTheme.naskhStyle(
                                      context,
                                      size: widget.settings.generalFontSize + 1,
                                      height: 1.9,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
