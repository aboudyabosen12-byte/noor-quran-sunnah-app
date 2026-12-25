import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';
import '../../data/bundled_hadith_data.dart';
import '../../models/hadith_model.dart';
import 'hadith_book_screen.dart';
import 'hadith_category_screen.dart';
import 'hadith_detail_screen.dart';

class HadithHomeScreen extends StatefulWidget {
  final SettingsController settings;

  const HadithHomeScreen({super.key, required this.settings});

  @override
  State<HadithHomeScreen> createState() => _HadithHomeScreenState();
}

class _HadithHomeScreenState extends State<HadithHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<HadithCategory> _categories = [];
  bool _loadingCats = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await IslamicApiService.instance.fetchHadithCategories();
    if (mounted) {
      setState(() {
        _categories = cats;
        _loadingCats = false;
      });
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الأحاديث والشروح'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: cs.primary,
          indicatorColor: cs.secondary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
          tabs: const [
            Tab(text: 'موسوعة الشروح والمعاني'),
            Tab(text: 'دواوين السنة الكاملة'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildExplainedTab(cs),
          _buildBooksTab(cs),
        ],
      ),
    );
  }

  Widget _buildExplainedTab(ColorScheme cs) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        IslamicHeroCard(
          palette: widget.settings.palette,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_stories_rounded, color: cs.secondary),
                  const SizedBox(width: 8),
                  const Text(
                    'شرح كل حديث بمعاني الكلمات',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'تصفح أكثر من ٤٢٠٠ حديث صحيح مع شرح مفصل، ومعاني المفردات الغريبة، والفوائد المستنبطة، والتخريج الكامل.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'أحاديث مختارة مشروحة (أوفلاين)',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...BundledHadithData.featuredExplained.map((h) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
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
                  child: const Icon(Icons.menu_book_rounded, size: 20),
                ),
                title: Text(
                  h.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${h.grade} • ${h.attribution} • ${AppConstants.toArabicDigits(h.wordsMeanings.length)} معانٍ للكلمات',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HadithDetailScreen(
                        settings: widget.settings,
                        preloadedHadith: h,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'تصنيفات الموسوعة الكاملة',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              'HadeethEnc',
              style: TextStyle(
                fontSize: 11,
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_loadingCats)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.48,
            ),
            itemCount: _categories.length,
            itemBuilder: (_, idx) {
              final cat = _categories[idx];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HadithCategoryScreen(
                          settings: widget.settings,
                          category: cat,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(
                          _categoryIcon(cat.id),
                          color: cs.secondary,
                          size: 26,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                height: 1.25,
                              ),
                            ),
                            Text(
                              '${AppConstants.toArabicDigits(cat.count)} حديث مشروح',
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildBooksTab(ColorScheme cs) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: AppConstants.hadithBooks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final book = AppConstants.hadithBooks[idx];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => HadithBookScreen(
                    settings: widget.settings,
                    book: book,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 54,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: cs.secondary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Icon(Icons.menu_book_rounded, color: cs.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                book.name,
                                style: const TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (book.isOfflineBundled)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'أوفلاين',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: cs.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Text(
                          book.author,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          book.countLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: cs.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_left_rounded),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _categoryIcon(String id) {
    switch (id) {
      case '1':
        return Icons.menu_book_rounded;
      case '2':
        return Icons.library_books_rounded;
      case '3':
        return Icons.verified_rounded;
      case '4':
        return Icons.balance_rounded;
      case '5':
        return Icons.volunteer_activism_rounded;
      case '6':
        return Icons.campaign_rounded;
      case '7':
        return Icons.history_edu_rounded;
      default:
        return Icons.auto_stories_rounded;
    }
  }
}
