import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/adhkar_data.dart';
import '../../data/duas_data.dart';
import '../../data/ruqyah_data.dart';
import '../../models/dhikr_model.dart';
import 'dhikr_session_screen.dart';

class AdhkarHomeScreen extends StatefulWidget {
  final SettingsController settings;
  final int initialTab;

  const AdhkarHomeScreen({
    super.key,
    required this.settings,
    this.initialTab = 0,
  });

  @override
  State<AdhkarHomeScreen> createState() => _AdhkarHomeScreenState();
}

class _AdhkarHomeScreenState extends State<AdhkarHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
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
        title: const Text('الأذكار والرقية والأدعية'),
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
            Tab(text: 'الأذكار اليومية'),
            Tab(text: 'الرقية الشرعية'),
            Tab(text: 'الأدعية الجامعة'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildAdhkarTab(cs),
          _buildRuqyahTab(cs),
          _buildDuasTab(cs),
        ],
      ),
    );
  }

  Widget _buildAdhkarTab(ColorScheme cs) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: AdhkarData.categories.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final cat = AdhkarData.categories[idx];
        return Card(
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.secondary.withValues(alpha: 0.4)),
              ),
              child: Icon(_iconFromName(cat.iconName), color: cs.primary),
            ),
            title: Text(
              cat.title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            subtitle: Text(
              '${cat.subtitle} • ${AppConstants.toArabicDigits(cat.items.length)} ذكر',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DhikrSessionScreen(
                    settings: widget.settings,
                    title: cat.title,
                    items: cat.items,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildRuqyahTab(ColorScheme cs) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Card(
          color: cs.primaryContainer.withValues(alpha: 0.55),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_rounded, color: cs.primary),
                    const SizedBox(width: 8),
                    const Text(
                      'آداب الرقية الشرعية الصحيحة',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'تُقرأ بيقين وتوكل على الله وحده بأن الشفاء بيده، مع النفث الخفيف في الكفين ومسح موضع الألم أو الجسد.',
                  style: TextStyle(fontSize: 13, height: 1.6),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DhikrSessionScreen(
                          settings: widget.settings,
                          title: 'جلسة الرقية الشرعية الكاملة',
                          items: const [
                            ...RuqyahData.quranRuqyah,
                            ...RuqyahData.sunnahRuqyah,
                          ],
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('بدء جلسة الرقية بعدّاد التكرار'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'أولاً: الرقية من القرآن الكريم',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
        ),
        const SizedBox(height: 8),
        ...RuqyahData.quranRuqyah.map((item) => _buildStaticDhikrCard(item, cs)),
        const SizedBox(height: 16),
        Text(
          'ثانياً: الرقية من السنة النبوية المطهرة',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
        ),
        const SizedBox(height: 8),
        ...RuqyahData.sunnahRuqyah.map((item) => _buildStaticDhikrCard(item, cs)),
      ],
    );
  }

  Widget _buildDuasTab(ColorScheme cs) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: DuasData.categories.length,
      itemBuilder: (_, idx) {
        final cat = DuasData.categories[idx];
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    Icon(_iconFromName(cat.iconName), color: cs.secondary, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      cat.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              ...cat.items.map(
                (item) => _buildStaticDhikrCard(item, cs, isDua: true),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStaticDhikrCard(
    DhikrItem item,
    ColorScheme cs, {
    bool isDua = false,
  }) {
    final isFav = isDua && widget.settings.favoriteDuaIds.contains(item.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                item.text,
                textAlign: TextAlign.justify,
                style: AppTheme.naskhStyle(
                  context,
                  size: widget.settings.generalFontSize + 2,
                  height: 1.9,
                ),
              ),
              if (item.virtue.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.virtue,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.targetCount > 1
                          ? '${item.reference} • التكرار: ${AppConstants.toArabicDigits(item.targetCount)} مرات'
                          : item.reference,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isDua)
                    IconButton(
                      tooltip: 'حفظ',
                      icon: Icon(
                        isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: isFav ? cs.error : cs.onSurfaceVariant,
                        size: 20,
                      ),
                      onPressed: () {
                        widget.settings.toggleFavoriteDua(item.id);
                        setState(() {});
                      },
                    ),
                  IconButton(
                    tooltip: 'نسخ',
                    icon: const Icon(Icons.copy_rounded, size: 19),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: item.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم النسخ بنجاح')),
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
                              '${item.text}\n(${item.reference})\n\nعبر تطبيق ${AppConstants.appName}',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFromName(String name) {
    switch (name) {
      case 'wb_sunny':
        return Icons.wb_sunny_rounded;
      case 'nights_stay':
        return Icons.nights_stay_rounded;
      case 'mosque':
        return Icons.mosque_rounded;
      case 'bedtime':
        return Icons.bedtime_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'favorite':
        return Icons.favorite_rounded;
      case 'favorite_border':
        return Icons.favorite_border_rounded;
      case 'auto_awesome':
        return Icons.auto_awesome_rounded;
      case 'volunteer_activism':
        return Icons.volunteer_activism_rounded;
      case 'explore':
        return Icons.explore_rounded;
      default:
        return Icons.menu_book_rounded;
    }
  }
}
