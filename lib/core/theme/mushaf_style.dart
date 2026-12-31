import 'package:material_ui/material_ui.dart';

/// خيارات ألوان برواز المصحف الشريف والصفحات المزخرفة
class MushafFrameStyle {
  final String id;
  final String name;
  final Color primary;
  final Color secondary;
  final Color dark;
  final Color badgeBg;
  final Color goldTrim;

  const MushafFrameStyle({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.dark,
    required this.badgeBg,
    this.goldTrim = const Color(0xFFC59B43),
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
      name: 'فيروزي المدينة المذهب',
      primary: Color(0xFF3FA9C7),
      secondary: Color(0xFF9AD9EC),
      dark: Color(0xFF0E536E),
      badgeBg: Color(0xFF9AD7EA),
      goldTrim: Color(0xFFC99D3E),
    ),
    MushafFrameStyle(
      id: 'sand_gold',
      name: 'بيج عتيق مذهب',
      primary: Color(0xFFC3A572),
      secondary: Color(0xFFE7D7B7),
      dark: Color(0xFF634824),
      badgeBg: Color(0xFFDDC89F),
      goldTrim: Color(0xFFB5862A),
    ),
    MushafFrameStyle(
      id: 'royal_emerald',
      name: 'زمردي الحرم الملكي',
      primary: Color(0xFF1F7A5D),
      secondary: Color(0xFF8CCAB4),
      dark: Color(0xFF073E2D),
      badgeBg: Color(0xFF95CCB6),
      goldTrim: Color(0xFFD4AD4E),
    ),
    MushafFrameStyle(
      id: 'golden_mushaf',
      name: 'ذهبي عثماني فاخر',
      primary: Color(0xFFC99B3B),
      secondary: Color(0xFFEFD99C),
      dark: Color(0xFF6B480A),
      badgeBg: Color(0xFFE7CC80),
      goldTrim: Color(0xFFA07418),
    ),
    MushafFrameStyle(
      id: 'andalusian_navy',
      name: 'لازوردي أندلسي',
      primary: Color(0xFF355E8E),
      secondary: Color(0xFF9DBADF),
      dark: Color(0xFF122B4C),
      badgeBg: Color(0xFFA4BEDF),
      goldTrim: Color(0xFFD1A94D),
    ),
    MushafFrameStyle(
      id: 'ottoman_burgundy',
      name: 'عنابي دمشقي فاخر',
      primary: Color(0xFF8E3B4D),
      secondary: Color(0xFFD8A4AF),
      dark: Color(0xFF4B1421),
      badgeBg: Color(0xFFD9A6B1),
      goldTrim: Color(0xFFD8B058),
    ),
    MushafFrameStyle(
      id: 'quiet_slate',
      name: 'رمادي فيروزي هادئ',
      primary: Color(0xFF607B89),
      secondary: Color(0xFFB6CAD3),
      dark: Color(0xFF243640),
      badgeBg: Color(0xFFB7C9D1),
      goldTrim: Color(0xFFC09C4F),
    ),
  ];

  static const List<MushafPaperStyle> paperStyles = [
    MushafPaperStyle(
      id: 'pure_white',
      name: 'أبيض ناصع (كالمطبوع)',
      background: Color(0xFFFFFFFF),
      textColor: Color(0xFF0C0D0F),
      mutedText: Color(0xFF4B5158),
    ),
    MushafPaperStyle(
      id: 'ivory_classic',
      name: 'عاجي المصحف الدافئ',
      background: Color(0xFFFCF6E8),
      textColor: Color(0xFF17120A),
      mutedText: Color(0xFF66563B),
    ),
    MushafPaperStyle(
      id: 'ice_blue',
      name: 'سماوي ناعم مريح',
      background: Color(0xFFF1F8FC),
      textColor: Color(0xFF0E1B22),
      mutedText: Color(0xFF426270),
    ),
    MushafPaperStyle(
      id: 'soft_mint',
      name: 'أخضر هادئ للعين',
      background: Color(0xFFEFF7F2),
      textColor: Color(0xFF0F2119),
      mutedText: Color(0xFF3A5F50),
    ),
    MushafPaperStyle(
      id: 'vintage_sepia',
      name: 'رق عتيق (سيبيا)',
      background: Color(0xFFF2E4C6),
      textColor: Color(0xFF221609),
      mutedText: Color(0xFF6C5335),
    ),
    MushafPaperStyle(
      id: 'night_emerald',
      name: 'ليلي زمردي داكن',
      background: Color(0xFF0B1A15),
      textColor: Color(0xFFF2ECDD),
      mutedText: Color(0xFFA0BEB2),
      isDark: true,
    ),
    MushafPaperStyle(
      id: 'amoled_black',
      name: 'أسود ليلي (AMOLED)',
      background: Color(0xFF050706),
      textColor: Color(0xFFEFEADF),
      mutedText: Color(0xFF9EA6A1),
      isDark: true,
    ),
  ];

  static MushafFrameStyle frameById(String id) =>
      frameStyles.firstWhere((e) => e.id == id, orElse: () => frameStyles.first);

  static MushafPaperStyle paperById(String id) =>
      paperStyles.firstWhere((e) => e.id == id, orElse: () => paperStyles.first);
}
