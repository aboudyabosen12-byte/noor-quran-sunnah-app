import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../models/hadith_model.dart';
import 'hadith_detail_screen.dart';

class HadithCategoryScreen extends StatefulWidget {
  final SettingsController settings;
  final HadithCategory category;

  const HadithCategoryScreen({
    super.key,
    required this.settings,
    required this.category,
  });

  @override
  State<HadithCategoryScreen> createState() => _HadithCategoryScreenState();
}

class _HadithCategoryScreenState extends State<HadithCategoryScreen> {
  final List<HadithSummary> _items = [];
  int _page = 1;
  int _lastPage = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadPage(1);
  }

  Future<void> _loadPage(int page) async {
    if (page == 1) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final res = await IslamicApiService.instance.fetchHadithsByCategory(
        categoryId: widget.category.id,
        page: page,
        perPage: 25,
      );
      if (mounted) {
        setState(() {
          if (page == 1) _items.clear();
          _items.addAll(res.items);
          _page = page;
          _lastPage = res.lastPage;
          _loading = false;
          _loadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  List<HadithSummary> get _filtered {
    if (_query.trim().isEmpty) return _items;
    return _items.where((h) => h.title.contains(_query.trim())).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.title),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث ضمن الأحاديث المحملة...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: cs.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
            child: _loading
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
                                onPressed: () => _loadPage(1),
                                child: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: list.length + (_page < _lastPage ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          if (idx == list.length) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: _loadingMore
                                    ? const CircularProgressIndicator()
                                    : FilledButton.tonalIcon(
                                        onPressed: () => _loadPage(_page + 1),
                                        icon: const Icon(Icons.expand_more_rounded),
                                        label: Text(
                                          'تحميل المزيد (صفحة ${AppConstants.toArabicDigits(_page + 1)} من ${AppConstants.toArabicDigits(_lastPage)})',
                                        ),
                                      ),
                              ),
                            );
                          }

                          final h = list[idx];
                          return Card(
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: cs.primaryContainer,
                                foregroundColor: cs.primary,
                                child: Text(
                                  AppConstants.toArabicDigits(idx + 1),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              title: Text(
                                h.title,
                                style: const TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.5,
                                ),
                              ),
                              subtitle: Text(
                                'اضغط لقراءة النص الكامل ومعاني الكلمات والشرح المفصل',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: cs.primary,
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_left_rounded),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => HadithDetailScreen(
                                      settings: widget.settings,
                                      hadithId: h.id,
                                      fallbackTitle: h.title,
                                    ),
                                  ),
                                );
                              },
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
