class DhikrCategory {
  final String id;
  final String title;
  final String subtitle;
  final String iconName;
  final List<DhikrItem> items;

  const DhikrCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconName,
    required this.items,
  });
}

class DhikrItem {
  final String id;
  final String text;
  final int targetCount;
  final String reference;
  final String virtue;
  final String category;

  const DhikrItem({
    required this.id,
    required this.text,
    this.targetCount = 1,
    this.reference = '',
    this.virtue = '',
    this.category = '',
  });
}

class TasbihItem {
  final String id;
  final String text;
  final String virtue;
  final int defaultTarget;
  final String group;
  final bool isCustom;

  const TasbihItem({
    required this.id,
    required this.text,
    this.virtue = '',
    this.defaultTarget = 33,
    this.group = 'تسبيح',
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'virtue': virtue,
        'defaultTarget': defaultTarget,
        'group': group,
        'isCustom': isCustom,
      };

  factory TasbihItem.fromJson(Map<String, dynamic> json) => TasbihItem(
        id: (json['id'] ?? '').toString(),
        text: (json['text'] ?? '').toString(),
        virtue: (json['virtue'] ?? '').toString(),
        defaultTarget: (json['defaultTarget'] as int?) ?? 33,
        group: (json['group'] ?? 'مخصص').toString(),
        isCustom: (json['isCustom'] as bool?) ?? true,
      );
}
