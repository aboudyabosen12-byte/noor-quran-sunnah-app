import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/settings_controller.dart';
import '../../models/dhikr_model.dart';

/// شاشة جلسة الأذكار التفاعلية بنفس روح ألوان البرواز وأرضية المصحف + حفظ الإنجاز اليومي
class DhikrSessionScreen extends StatefulWidget {
  final SettingsController settings;
  final String title;
  final List<DhikrItem> items;
  final String? categoryId;

  const DhikrSessionScreen({
    super.key,
    required this.settings,
    required this.title,
    required this.items,
    this.categoryId,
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
      if (widget.categoryId != null && _completedCount == widget.items.length) {
        widget.settings.markAdhkarCompletedToday(widget.categoryId!);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ما شاء الله! أتممت ${widget.title} اليوم ✓'),
          ),
        );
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
    final paper = widget.settings.activeMushafPaper;
    final frame = widget.settings.activeMushafFrame;
    final progress = widget.items.isEmpty
        ? 0.0
        : _completedCount / widget.items.length;
    final allDone =
        widget.items.isNotEmpty && _completedCount == widget.items.length;

    return Scaffold(
      backgroundColor: paper.background,
      appBar: AppBar(
        backgroundColor: paper.background,
        foregroundColor: paper.textColor,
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
                          ? 'ما شاء الله! أتممت الورد كاملاً ✓'
                          : 'أنجزت ${AppConstants.toArabicDigits(_completedCount)} من ${AppConstants.toArabicDigits(widget.items.length)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: allDone ? frame.primary : paper.textColor,
                      ),
                    ),
                    Text(
                      '${AppConstants.toArabicDigits((progress * 100).round())}٪',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: frame.dark,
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
                    backgroundColor: frame.primary.withValues(alpha: 0.16),
                    color: frame.primary,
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
                final remaining =
                    (item.targetCount - current).clamp(0, item.targetCount);
                final done = current >= item.targetCount;

                return AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: done ? 0.65 : 1.0,
                  child: Material(
                    color: paper.isDark
                        ? Color.lerp(paper.background, Colors.white, 0.05)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _tapItem(idx),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: (done ? frame.secondary : frame.primary)
                                .withValues(alpha: 0.45),
                            width: 1.3,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              item.text,
                              textAlign: TextAlign.justify,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: widget.settings.generalFontSize + 2,
                                height: 1.9,
                                color: paper.textColor,
                              ),
                            ),
                            if (item.virtue.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                item.virtue,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: paper.mutedText,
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
                                      color: paper.isDark
                                          ? frame.secondary
                                          : frame.dark,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.share_rounded,
                                    size: 19,
                                    color: paper.mutedText,
                                  ),
                                  onPressed: () {
                                    SharePlus.instance.share(
                                      ShareParams(
                                        text:
                                            '${item.text}\n(${item.reference})',
                                      ),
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
                                    color: done ? frame.secondary : frame.primary,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    done
                                        ? 'تم ✓'
                                        : 'متبقٍ ${AppConstants.toArabicDigits(remaining)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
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
