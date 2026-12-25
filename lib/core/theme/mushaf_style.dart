import 'package:material_ui/material_ui.dart';

/// خيارات ألوان برواز المصحف الشريف والصفحات المزخرفة
class MushafFrameStyle {
  final String id;
  final String name;
  final Color primary;
  final Color secondary;
  final Color dark;
  final Color badgeBg;

  const MushafFrameStyle({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.dark,
    required this.badgeBg,
  });
}

/// خيارات ألوان أرضية صفحة المصحف
class MushafPaperStyle {
  final String id;
  final String name;
  final Color background;
  final Color textColor;
  final Color mutedText;
  final bool isDark;

  const MushafPaperStyle({
    required this.id,
    required this.name,
    required this.background,
    required this.textColor,
    required this.mutedText,
    this.isDark = false,
  });
}

enum MushafScrollMode {
  horizontal, // عرضي بالتاتش من اليمين إلى الشمال
  vertical, // طولي بالتمرير الرأسي
}

class MushafThemes {
  MushafThemes._();

  static const List<MushafFrameStyle> frameStyles = [
    MushafFrameStyle(
      id: 'madinah_turquoise',
      name: 'فيروزي المصحف (كلاسيكي)',
      primary: Color(0xFF1F9AC6),
      secondary: Color(0xFF69C5E4),
      dark: Color(0xFF0E6487),
      badgeBg: Color(0xFFEAF7FC),
    ),
    MushafFrameStyle(
      id: 'royal_emerald',
      name: 'أخضر زمردي ملكي',
      primary: Color(0xFF0F6B50),
      secondary: Color(0xFFC9A24B),
      dark: Color(0xFF084231),
      badgeBg: Color(0xFFECF6F2),
    ),
    MushafFrameStyle(
      id: 'golden_mushaf',
      name: 'ذهبي مذهب فاخر',
      primary: Color(0xFFB3862E),
      secondary: Color(0xFFE0C06D),
      dark: Color(0xFF735212),
      badgeBg: Color(0xFFFBF5E4),
    ),
    MushafFrameStyle(
      id: 'andalusian_navy',
      name: 'كحلي أندلسي',
      primary: Color(0xFF1C4775),
      secondary: Color(0xFF6A94BD),
      dark: Color(0xFF0E2947),
      badgeBg: Color(0xFFEEF3F9),
    ),
    MushafFrameStyle(
      id: 'ottoman_burgundy',
      name: 'عنابي عثماني',
      primary: Color(0xFF8B2E3E),
      secondary: Color(0xFFD2925E),
      dark: Color(0xFF561823),
      badgeBg: Color(0xFFFAEEF0),
    ),
    MushafFrameStyle(
      id: 'warm_bronze',
      name: 'بني ترابي دافئ',
      primary: Color(0xFF7A5432),
      secondary: Color(0xFFC59B6D),
      dark: Color(0xFF4A311B),
      badgeBg: Color(0xFFF7F0E8),
    ),
    MushafFrameStyle(
      id: 'quiet_slate',
      name: 'رمادي ليلي هادئ',
      primary: Color(0xFF455A64),
      secondary: Color(0xFF90A4AE),
      dark: Color(0xFF263238),
      badgeBg: Color(0xFFECEFF1),
    ),
  ];

  static const List<MushafPaperStyle> paperStyles = [
    MushafPaperStyle(
      id: 'ice_blue',
      name: 'سماوي أبيض ناعم (كالصورة)',
      background: Color(0xFFECF7FB),
      textColor: Color(0xFF142126),
      mutedText: Color(0xFF456470),
    ),
    MushafPaperStyle(
      id: 'ivory_classic',
      name: 'عاجي المصحف الدافئ',
      background: Color(0xFFFBF5E6),
      textColor: Color(0xFF221A0E),
      mutedText: Color(0xFF6B5A3E),
    ),
    MushafPaperStyle(
      id: 'pure_white',
      name: 'أبيض نقي مشرق',
      background: Color(0xFFFFFFFF),
      textColor: Color(0xFF181C1A),
      mutedText: Color(0xFF55615C),
    ),
    MushafPaperStyle(
      id: 'soft_mint',
      name: 'أخضر هادئ مريح للعين',
      background: Color(0xFFEDF6F1),
      textColor: Color(0xFF13221C),
      mutedText: Color(0xFF3E6153),
    ),
    MushafPaperStyle(
      id: 'vintage_sepia',
      name: 'ورقي عتيق (سيبيا)',
      background: Color(0xFFF3E6CB),
      textColor: Color(0xFF2D2010),
      mutedText: Color(0xFF6E5739),
    ),
    MushafPaperStyle(
      id: 'night_emerald',
      name: 'ليلي زمردي داكن',
      background: Color(0xFF0D1D18),
      textColor: Color(0xFFEDE8DC),
      mutedText: Color(0xFFA2BEB3),
      isDark: true,
    ),
    MushafPaperStyle(
      id: 'amoled_black',
      name: 'أسود ليلي مريح (AMOLED)',
      background: Color(0xFF0A0C0B),
      textColor: Color(0xFFEAE6DC),
      mutedText: Color(0xFF9EA6A2),
      isDark: true,
    ),
  ];

  static MushafFrameStyle frameById(String id) =>
      frameStyles.firstWhere((e) => e.id == id, orElse: () => frameStyles.first);

  static MushafPaperStyle paperById(String id) =>
      paperStyles.firstWhere((e) => e.id == id, orElse: () => paperStyles.first);
}
