import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/radio_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/utils/arabic_text_utils.dart';
import '../../core/widgets/islamic_card.dart';

/// شاشة الإذاعات الإسلامية المباشرة (تعمل على شبكة الجوال 3G/4G/5G و Wi-Fi)
class RadioScreen extends StatefulWidget {
  final SettingsController settings;

  const RadioScreen({super.key, required this.settings});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  String _selectedCat = 'all';
  String _query = '';
  final _searchCtrl = TextEditingController();

  RadioService get radio => RadioService.instance;

  @override
  void initState() {
    super.initState();
    radio.loadPreferencesAndCatalog();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatSleep(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '${AppConstants.toArabicDigits(m)}:${AppConstants.toArabicDigits(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cats = [
      ('all', 'الكل'),
      ('fav', 'المفضلة'),
      ('haramain', 'القاهرة والحرمين'),
      ('reciters', 'كبار القراء'),
      ('knowledge', 'تفسير وسيرة'),
      ('adhkar', 'رقية وأذكار'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('إذاعات القرآن المباشرة'),
        actions: [
          IconButton(
            tooltip: 'تحديث قائمة الإذاعات',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: radio.refreshRemoteCatalog,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: radio,
        builder: (context, _) {
          final active = radio.currentStation ?? radio.stations.first;
          final normQ = ArabicTextUtils.normalize(_query);
          final filtered = radio.stations.where((st) {
            if (_selectedCat == 'fav' && !radio.favorites.contains(st.id)) {
              return false;
            }
            if (_selectedCat != 'all' &&
                _selectedCat != 'fav' &&
                st.category != _selectedCat) {
              return false;
            }
            if (normQ.isNotEmpty) {
              final normName = ArabicTextUtils.normalize(st.name);
              if (!normName.contains(normQ)) return false;
            }
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
            children: [
              // مشغل الاستوديو الفاخر
              IslamicHeroCard(
                palette: widget.settings.palette,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: radio.isPlaying
                                ? Colors.greenAccent.withValues(alpha: 0.22)
                                : Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: radio.isPlaying
                                  ? Colors.greenAccent
                                  : Colors.white30,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                radio.isPlaying
                                    ? Icons.graphic_eq_rounded
                                    : Icons.radio_rounded,
                                size: 14,
                                color: radio.isPlaying
                                    ? Colors.greenAccent
                                    : cs.secondary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                radio.isBuffering
                                    ? 'جاري الاتصال بالبث...'
                                    : radio.isPlaying
                                        ? 'بث مباشر • شبكة الجوال'
                                        : 'جاهز للبث المباشر',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (radio.sleepRemainingSec > 0)
                          Text(
                            '⏱ ${_formatSleep(radio.sleepRemainingSec)}',
                            style: TextStyle(
                              color: cs.secondary,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      active.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 17.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      active.subtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    if (radio.error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        radio.error!,
                        style: const TextStyle(
                          color: Color(0xFFFFD180),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.14),
                            foregroundColor: Colors.white,
                          ),
                          tooltip: 'الإذاعة السابقة',
                          icon: const Icon(Icons.skip_next_rounded),
                          onPressed: radio.playPrevious,
                        ),
                        const SizedBox(width: 14),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: cs.secondary,
                            foregroundColor: const Color(0xFF141106),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 26, vertical: 12),
                          ),
                          onPressed: radio.togglePlayPause,
                          icon: radio.isBuffering
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF141106),
                                  ),
                                )
                              : Icon(
                                  radio.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 24,
                                ),
                          label: Text(
                            radio.isPlaying ? 'إيقاف البث' : 'تشغيل البث',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.14),
                            foregroundColor: Colors.white,
                          ),
                          tooltip: 'الإذاعة التالية',
                          icon: const Icon(Icons.skip_previous_rounded),
                          onPressed: radio.playNext,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // شريط الصوت
                    Row(
                      children: [
                        const Icon(Icons.volume_down_rounded,
                            color: Colors.white70, size: 19),
                        Expanded(
                          child: Slider(
                            value: radio.volume,
                            activeColor: cs.secondary,
                            inactiveColor: Colors.white24,
                            onChanged: radio.setVolume,
                          ),
                        ),
                        const Icon(Icons.volume_up_rounded,
                            color: Colors.white70, size: 19),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => radio.setDataSaver(!radio.dataSaver),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.data_saver_on_rounded,
                                  color: radio.dataSaver
                                      ? Colors.greenAccent
                                      : Colors.white60,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    radio.dataSaver
                                        ? 'موفر الباقة نشط'
                                        : 'جودة قياسية',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        PopupMenuButton<int>(
                          tooltip: 'مؤقت النوم',
                          onSelected: radio.setSleepTimerMinutes,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.bedtime_rounded,
                                    color: Colors.white, size: 15),
                                SizedBox(width: 5),
                                Text(
                                  'مؤقت النوم',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 0, child: Text('إيقاف المؤقت')),
                            PopupMenuItem(value: 15, child: Text('بعد ١٥ دقيقة')),
                            PopupMenuItem(value: 30, child: Text('بعد ٣٠ دقيقة')),
                            PopupMenuItem(value: 45, child: Text('بعد ٤٥ دقيقة')),
                            PopupMenuItem(value: 60, child: Text('بعد ساعة')),
                            PopupMenuItem(value: 90, child: Text('بعد ساعة ونصف')),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // البحث
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم الإذاعة أو القارئ...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // تصنيفات الإذاعات
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: cats.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final (id, label) = cats[i];
                    return ChoiceChip(
                      label: Text(label, style: const TextStyle(fontSize: 12)),
                      selected: _selectedCat == id,
                      onSelected: (_) => setState(() => _selectedCat = id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),

              if (radio.loadingCatalog)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),

              Text(
                'عدد المحطات المتاحة: ${AppConstants.toArabicDigits(filtered.length)} • يتوقف الراديو تلقائياً لحظة الأذان',
                style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 8),

              // قائمة المحطات
              ...filtered.map((st) {
                final isCurrent = radio.currentStation?.id == st.id;
                final isFav = radio.favorites.contains(st.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    color: isCurrent
                        ? cs.primaryContainer.withValues(alpha: 0.58)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: isCurrent
                          ? BorderSide(color: cs.primary, width: 1.4)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      onTap: () {
                        if (isCurrent) {
                          radio.togglePlayPause();
                        } else {
                          radio.playStation(st);
                        }
                      },
                      leading: CircleAvatar(
                        backgroundColor: isCurrent
                            ? cs.primary
                            : cs.secondary.withValues(alpha: 0.16),
                        foregroundColor: isCurrent ? Colors.white : cs.primary,
                        child: Icon(
                          isCurrent && radio.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      title: Text(
                        st.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: isCurrent ? cs.primary : null,
                        ),
                      ),
                      subtitle: Text(
                        st.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: IconButton(
                        tooltip: 'مفضلة',
                        icon: Icon(
                          isFav
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: isFav ? cs.secondary : cs.onSurfaceVariant,
                        ),
                        onPressed: () => radio.toggleFavorite(st.id),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
