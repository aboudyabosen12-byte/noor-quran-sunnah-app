/// نموذج نغمة إشعار الأذكار المخصصة
class DhikrToneOption {
  final String id;
  final String name;
  final String subtitle;

  const DhikrToneOption({
    required this.id,
    required this.name,
    required this.subtitle,
  });
}

/// نموذج شكل بطاقة الذكر العائمة
class OverlayStyleOption {
  final String id;
  final String name;
  final int primaryHex;
  final int secondaryHex;
  final int borderHex;
  final int textHex;

  const OverlayStyleOption({
    required this.id,
    required this.name,
    required this.primaryHex,
    required this.secondaryHex,
    required this.borderHex,
    required this.textHex,
  });
}

/// كتالوج نغمات وتصميمات تنبيهات الأذكار العائمة (بدون مؤذن)
class DhikrAlertCatalog {
  DhikrAlertCatalog._();

  /// نغمات تنبيه الأذكار العائمة والإشعارات
  static const List<DhikrToneOption> dhikrTones = [
    DhikrToneOption(
      id: 'breeze',
      name: 'نسمة إيمانية',
      subtitle: 'جرس توافقي دافئ ومريح للأذن',
    ),
    DhikrToneOption(
      id: 'fajr',
      name: 'رنين الفجر',
      subtitle: 'نغمة صاعدة هادئة بنمط مشرق',
    ),
    DhikrToneOption(
      id: 'serenity',
      name: 'قطرة سكينة',
      subtitle: 'رنين قصير ناعم وغير مزعج',
    ),
    DhikrToneOption(
      id: 'soft',
      name: 'وتر هادئ',
      subtitle: 'تدرج دافئ لطيف في الخلفية',
    ),
    DhikrToneOption(
      id: 'system',
      name: 'نغمة النظام الافتراضية',
      subtitle: 'استخدام نغمة إشعارات الهاتف',
    ),
    DhikrToneOption(
      id: 'none',
      name: 'صامت تماماً',
      subtitle: 'إظهار الذكر بصمت بدون صوت',
    ),
  ];

  /// 4 تصميمات فاخرة لبطاقة الذكر العائمة فوق التطبيقات
  static const List<OverlayStyleOption> overlayStyles = [
    OverlayStyleOption(
      id: 'emerald',
      name: 'زمردي ملكي',
      primaryHex: 0xFF0E6E54,
      secondaryHex: 0xFF04261D,
      borderHex: 0xFFE5C467,
      textHex: 0xFFFFFFFF,
    ),
    OverlayStyleOption(
      id: 'obsidian',
      name: 'أوبسيديان ليلي',
      primaryHex: 0xFF1B1E21,
      secondaryHex: 0xFF08090A,
      borderHex: 0xFFD4AF5A,
      textHex: 0xFFFAF8F2,
    ),
    OverlayStyleOption(
      id: 'ivory',
      name: 'عاجي مصحفي',
      primaryHex: 0xFFFFFDF7,
      secondaryHex: 0xFFEFE4C9,
      borderHex: 0xFF0D614A,
      textHex: 0xFF132A22,
    ),
    OverlayStyleOption(
      id: 'midnight',
      name: 'أزرق لازوردي',
      primaryHex: 0xFF142C56,
      secondaryHex: 0xFF071124,
      borderHex: 0xFFDEC068,
      textHex: 0xFFF4F8FF,
    ),
  ];
}
