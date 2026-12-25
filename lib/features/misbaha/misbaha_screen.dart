import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/tasbihat_data.dart';
import '../../models/dhikr_model.dart';

/// المسبحة الإلكترونية الذكية الشاملة (38+ تسبيحاً مأثوراً + إضافة مخصص + تغيير تلقائي)
class MisbahaScreen extends StatefulWidget {
  final SettingsController settings;

  const MisbahaScreen({super.key, required this.settings});

  @override
  State<MisbahaScreen> createState() => _MisbahaScreenState();
}

class _MisbahaScreenState extends State<MisbahaScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.93).animate(
      CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  Future<void> _onTapTasbih() async {
    _bounceCtrl.forward(from: 0).then((_) => _bounceCtrl.reverse());
    if (widget.settings.misbahaHaptics) {
      HapticFeedback.lightImpact();
    }
    final completed = await widget.settings.incrementTasbih();
    if (completed) {
      if (widget.settings.misbahaHaptics) {
        HapticFeedback.heavyImpact();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(
              widget.settings.autoAdvanceTasbih
                  ? 'تقبل الله! تم الانتقال تلقائياً إلى الذكر التالي'
                  : 'ما شاء الله! أتممت العدد المطلوب',
            ),
          ),
        );
      }
    }
  }

  void _openTasbihPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _TasbihPickerSheet(settings: widget.settings),
    );
  }

  void _openAddCustomDialog() {
    final textCtrl = TextEditingController();
    final virtueCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '33');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'إضافة تسبيح مخصص',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'نص الذكر أو التسبيح',
                hintText: 'مثال: اللهم اغفر لي ولوالدي',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'العدد المستهدف',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: virtueCtrl,
              decoration: const InputDecoration(
                labelText: 'فضل الذكر أو ملاحظة (اختياري)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final text = textCtrl.text.trim();
              if (text.isEmpty) return;
              final count = int.tryParse(targetCtrl.text.trim()) ?? 33;
              widget.settings.addCustomTasbih(
                text,
                count < 0 ? 0 : count,
                virtueCtrl.text,
              );
              Navigator.pop(ctx);
            },
            child: const Text('حفظ واختيار'),
          ),
        ],
      ),
    );
  }

  void _nextTasbih() {
    final list = widget.settings.allTasbihat;
    final idx =
        list.indexWhere((t) => t.id == widget.settings.activeTasbihId);
    final next = list[(idx + 1) % list.length];
    widget.settings.selectTasbih(next);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.settings;
    final active = s.activeTasbih;
    final target = s.targetCount;
    final progress = target > 0 ? (s.currentCount / target).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المسبحة الذكية الشاملة'),
        actions: [
          IconButton(
            tooltip: 'إضافة تسبيح مخصص',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _openAddCustomDialog,
          ),
          IconButton(
            tooltip: 'تصفير العداد الحالي',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: s.resetCurrentTasbih,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            // إحصائيات سريعة
            Row(
              children: [
                Expanded(
                  child: _StatPill(
                    label: 'تسبيح اليوم',
                    value: AppConstants.toArabicDigits(s.todayTotal),
                    icon: Icons.today_rounded,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatPill(
                    label: 'الإجمالي الكلي',
                    value: AppConstants.toArabicDigits(s.lifetimeTotal),
                    icon: Icons.workspace_premium_rounded,
                    color: cs.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // بطاقة الذكر النشط مع زر التبديل
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _openTasbihPicker,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: cs.secondaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              active.group,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: cs.onSecondaryContainer,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _openTasbihPicker,
                            icon: const Icon(Icons.list_alt_rounded, size: 17),
                            label: const Text('جميع التسبيحات'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        active.text,
                        textAlign: TextAlign.center,
                        style: AppTheme.naskhStyle(
                          context,
                          size: 22,
                          height: 1.7,
                          weight: FontWeight.w700,
                          color: cs.primary,
                        ),
                      ),
                      if (active.virtue.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          active.virtue,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),

            // دائرة المسبحة التفاعلية بالخرز والذهب
            Center(
              child: GestureDetector(
                onTap: _onTapTasbih,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: SizedBox(
                    width: 268,
                    height: 268,
                    child: CustomPaint(
                      painter: _BeadRingPainter(
                        progress: progress,
                        totalBeads: target > 0 && target <= 34 ? target : 33,
                        activeColor: cs.secondary,
                        trackColor: cs.primary.withValues(alpha: 0.16),
                      ),
                      child: Center(
                        child: Container(
                          width: 204,
                          height: 204,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                Color.lerp(cs.primary, cs.secondary, 0.15)!,
                                cs.primary,
                                Color.lerp(cs.primary, Colors.black, 0.25)!,
                              ],
                            ),
                            border: Border.all(
                              color: cs.secondary.withValues(alpha: 0.75),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: cs.primary.withValues(alpha: 0.32),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                AppConstants.toArabicDigits(s.currentCount),
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 54,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.05,
                                ),
                              ),
                              Text(
                                target > 0
                                    ? 'من ${AppConstants.toArabicDigits(target)}'
                                    : 'عدّ مفتوح ∞',
                                style: TextStyle(
                                  color: cs.secondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'اضغط للتسبيح',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // اختيار الهدف السريع
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [33, 99, 100, 1000, 0].map((v) {
                final selected = s.targetCount == v;
                return ChoiceChip(
                  label: Text(
                    v == 0 ? 'مفتوح ∞' : AppConstants.toArabicDigits(v),
                  ),
                  selected: selected,
                  selectedColor: cs.primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : cs.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => s.setTargetCount(v),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // أزرار التحكم السريعة
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _nextTasbih,
                    icon: const Icon(Icons.skip_next_rounded),
                    label: const Text('التسبيح التالي'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _openAddCustomDialog,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('تسبيح مخصص'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // إعدادات المسبحة المدمجة
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text(
                      'تبديل التسبيح تلقائياً عند إتمام العدد',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'ينتقل للذكر التالي تلقائياً فور الوصول للهدف',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: s.autoAdvanceTasbih,
                    onChanged: s.setAutoAdvanceTasbih,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text(
                      'اهتزاز لطيف مع كل تسبيحة',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    value: s.misbahaHaptics,
                    onChanged: s.setMisbahaHaptics,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BeadRingPainter extends CustomPainter {
  final double progress;
  final int totalBeads;
  final Color activeColor;
  final Color trackColor;

  _BeadRingPainter({
    required this.progress,
    required this.totalBeads,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    final filledCount = (progress * totalBeads).round();

    for (var i = 0; i < totalBeads; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / totalBeads);
      final pos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      final isFilled = i < filledCount;
      canvas.drawCircle(
        pos,
        isFilled ? 5.6 : 4.1,
        Paint()..color = isFilled ? activeColor : trackColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BeadRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.totalBeads != totalBeads ||
      oldDelegate.activeColor != activeColor;
}

class _TasbihPickerSheet extends StatefulWidget {
  final SettingsController settings;

  const _TasbihPickerSheet({required this.settings});

  @override
  State<_TasbihPickerSheet> createState() => _TasbihPickerSheetState();
}

class _TasbihPickerSheetState extends State<_TasbihPickerSheet> {
  String _selectedGroup = 'الكل';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final all = widget.settings.allTasbihat;
    final groups = [
      ...TasbihatData.groups,
      if (widget.settings.customTasbihat.isNotEmpty) 'مخصص',
    ];
    final items = _selectedGroup == 'الكل'
        ? all
        : all.where((t) => t.group == _selectedGroup).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      builder: (_, ctrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              'جميع التسبيحات والأوراد (${AppConstants.toArabicDigits(all.length)})',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: groups.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final g = groups[idx];
                final sel = g == _selectedGroup;
                return ChoiceChip(
                  label: Text(g),
                  selected: sel,
                  selectedColor: cs.primary,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : cs.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedGroup = g),
                );
              },
            ),
          ),
          const Divider(height: 16),
          Expanded(
            child: ListView.separated(
              controller: ctrl,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final TasbihItem item = items[idx];
                final isSelected =
                    item.id == widget.settings.activeTasbihId;
                return Card(
                  color: isSelected
                      ? cs.primaryContainer.withValues(alpha: 0.5)
                      : null,
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    title: Text(
                      item.text,
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                    subtitle: Text(
                      '${item.group} • العدد المقترح: ${AppConstants.toArabicDigits(item.defaultTarget)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: item.isCustom
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () {
                              widget.settings.deleteCustomTasbih(item.id);
                              setState(() {});
                            },
                          )
                        : isSelected
                            ? Icon(Icons.check_circle_rounded, color: cs.primary)
                            : null,
                    onTap: () {
                      widget.settings.selectTasbih(item);
                      Navigator.pop(context);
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
