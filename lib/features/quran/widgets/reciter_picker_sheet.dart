import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/islamic_api_service.dart';
import '../../../core/utils/arabic_text_utils.dart';

/// نافذة اختيار القارئ من بين أكثر من 215 قارئاً كاملاً مع البحث وتصفية الرواية/الأسلوب
class ReciterPickerSheet extends StatefulWidget {
  final String selectedReciterId;
  final ValueChanged<ReciterInfo> onSelected;

  const ReciterPickerSheet({
    super.key,
    required this.selectedReciterId,
    required this.onSelected,
  });

  @override
  State<ReciterPickerSheet> createState() => _ReciterPickerSheetState();
}

class _ReciterPickerSheetState extends State<ReciterPickerSheet> {
  List<ReciterInfo> _all = AppConstants.reciters;
  bool _loading = true;
  String _query = '';
  String _styleFilter = 'الكل';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await IslamicApiService.instance.loadAllReciters();
    if (mounted) {
      setState(() {
        _all = list;
        _loading = false;
      });
    }
  }

  List<ReciterInfo> get _filtered {
    final normQ = ArabicTextUtils.normalize(_query);
    return _all.where((r) {
      if (_styleFilter == 'مرتل' && !r.style.contains('مرتل')) return false;
      if (_styleFilter == 'مجود' && !r.style.contains('مجود')) return false;
      if (_styleFilter == 'معلم' && !r.style.contains('معلم')) return false;
      if (_styleFilter == 'ورش' && !r.style.contains('ورش')) return false;
      if (normQ.isEmpty) return true;
      return ArabicTextUtils.normalize(r.name).contains(normQ) ||
          ArabicTextUtils.normalize(r.style).contains(normQ);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = _filtered;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (_, ctrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'اختر القارئ (${AppConstants.toArabicDigits(_all.length)} قارئاً كاملاً)',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث باسم القارئ (مثال: المنشاوي، الحصري، الدوسري)...',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                filled: true,
                fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['الكل', 'مرتل', 'مجود', 'معلم', 'ورش'].map((f) {
                final sel = f == _styleFilter;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: sel,
                    selectedColor: cs.primary,
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : cs.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _styleFilter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 14),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('لا يوجد قارئ مطابق للبحث'))
                : ListView.builder(
                    controller: ctrl,
                    itemCount: items.length,
                    itemBuilder: (_, idx) {
                      final r = items[idx];
                      final selected = r.id == widget.selectedReciterId;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: selected
                              ? cs.primary
                              : cs.primaryContainer,
                          foregroundColor: selected ? Colors.white : cs.primary,
                          child: Icon(
                            selected
                                ? Icons.check_rounded
                                : Icons.record_voice_over_rounded,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          r.name,
                          style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Text(
                          r.style,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        onTap: () {
                          widget.onSelected(r);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
