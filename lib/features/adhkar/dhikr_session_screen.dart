import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../models/dhikr_model.dart';

/// شاشة جلسة الأذكار التفاعلية مع عداد تكرار لكل ذكر والانتقال التلقائي
class DhikrSessionScreen extends StatefulWidget {
  final SettingsController settings;
  final String title;
  final List<DhikrItem> items;

  const DhikrSessionScreen({
    super.key,
    required this.settings,
    required this.title,
    required this.items,
  });

  @override
  State<DhikrSessionScreen> createState() => _DhikrSessionScreenState();
}

class _DhikrSessionScreenState extends State<DhikrSessionScreen> {
  late final List<int> _counts;

  @override
  void initState() {
    super.initState();
    _counts = List.filled(widget.items.length, 0);
  }

  int get _completedCount {
    var done = 0;
    for (var i = 0; i < widget.items.length; i++) {
      if (_counts[i] >= widget.items[i].targetCount) done++;
    }
    return done;
  }

  void _tapItem(int index) {
    final target = widget.items[index].targetCount;
    if (_counts[index] >= target) return;
    HapticFeedback.lightImpact();
    setState(() {
      _counts[index]++;
      if (_counts[index] >= target) {
        HapticFeedback.mediumImpact();
      }
    });
  }

  void _resetAll() {
    setState(() {
      for (var i = 0; i < _counts.length; i++) {
        _counts[i] = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final progress = widget.items.isEmpty
        ? 0.0
        : _completedCount / widget.items.length;
    final allDone =
        widget.items.isNotEmpty && _completedCount == widget.items.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'إعادة التصفير',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _resetAll,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      allDone
                          ? 'ما شاء الله! أتممت الورد كاملاً'
                          : 'أنجزت ${AppConstants.toArabicDigits(_completedCount)} من ${AppConstants.toArabicDigits(widget.items.length)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: allDone ? cs.primary : cs.onSurface,
                      ),
                    ),
                    Text(
                      '${AppConstants.toArabicDigits((progress * 100).round())}٪',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: cs.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: cs.surfaceContainerHighest,
                    color: allDone ? cs.secondary : cs.primary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              itemCount: widget.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final item = widget.items[idx];
                final current = _counts[idx];
                final remaining = (item.targetCount - current).clamp(0, item.targetCount);
                final done = current >= item.targetCount;

                return AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: done ? 0.66 : 1.0,
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _tapItem(idx),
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
                              Text(
                                item.virtue,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.reference,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: cs.primary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.share_rounded, size: 19),
                                  onPressed: () {
                                    SharePlus.instance.share(
                                      ShareParams(text: '${item.text}\n(${item.reference})'),
                                    );
                                  },
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: done ? cs.secondary : cs.primary,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    done
                                        ? 'تم ✓'
                                        : 'متبقٍ ${AppConstants.toArabicDigits(remaining)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: done
                                          ? const Color(0xFF1F1604)
                                          : Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
