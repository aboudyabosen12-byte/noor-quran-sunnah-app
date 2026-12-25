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
      name: 'سماوي المصحف (مطابق للصورة)',
      primary: Color(0xFF7FD2F3),
      secondary: Color(0xFFB8E8FA),
      dark: Color(0xFF196B8C),
      badgeBg: Color(0xFF93D9F5),
    ),
    MushafFrameStyle(
      id: 'sand_gold',
      name: 'بيج ذهبي (مطابق للصورة)',
      primary: Color(0xFFCCB690),
      secondary: Color(0xFFE3D5BC),
      dark: Color(0xFF6B5332),
      badgeBg: Color(0xFFD6C2A0),
    ),
    MushafFrameStyle(
      id: 'royal_emerald',
      name: 'أخضر زمردي ملكي',
      primary: Color(0xFF6DB39A),
      secondary: Color(0xFFB5DDD0),
      dark: Color(0xFF0A4D39),
      badgeBg: Color(0xFF96CEBA),
    ),
    MushafFrameStyle(
      id: 'golden_mushaf',
      name: 'ذهبي مذهب فاخر',
      primary: Color(0xFFD5B05A),
      secondary: Color(0xFFECDA9F),
      dark: Color(0xFF6D4C0E),
      badgeBg: Color(0xFFE2C67E),
    ),
    MushafFrameStyle(
      id: 'andalusian_navy',
      name: 'كحلي أندلسي',
      primary: Color(0xFF769AC2),
      secondary: Color(0xFFB9CDE2),
      dark: Color(0xFF153457),
      badgeBg: Color(0xFF98B5D4),
    ),
    MushafFrameStyle(
      id: 'ottoman_burgundy',
      name: 'عنابي عثماني',
      primary: Color(0xFFC27B88),
      secondary: Color(0xFFE3BBC2),
      dark: Color(0xFF631C2A),
      badgeBg: Color(0xFFD49AA5),
    ),
    MushafFrameStyle(
      id: 'quiet_slate',
      name: 'رمادي هادئ',
      primary: Color(0xFF95A8B2),
      secondary: Color(0xFFCAD6DC),
      dark: Color(0xFF2B3B42),
      badgeBg: Color(0xFFB3C3CB),
    ),
  ];

  static const List<MushafPaperStyle> paperStyles = [
    MushafPaperStyle(
      id: 'pure_white',
      name: 'أبيض نقي (كالمطبوع)',
      background: Color(0xFFFFFFFF),
      textColor: Color(0xFF0D0E10),
      mutedText: Color(0xFF4A5056),
    ),
    MushafPaperStyle(
      id: 'ivory_classic',
      name: 'عاجي المصحف الدافئ',
      background: Color(0xFFFDF8EE),
      textColor: Color(0xFF14110B),
      mutedText: Color(0xFF62543B),
    ),
    MushafPaperStyle(
      id: 'ice_blue',
      name: 'سماوي ناعم مريح',
      background: Color(0xFFF3FAFD),
      textColor: Color(0xFF0F1A1F),
      mutedText: Color(0xFF456470),
    ),
    MushafPaperStyle(
      id: 'soft_mint',
      name: 'أخضر هادئ للعين',
      background: Color(0xFFF1F8F4),
      textColor: Color(0xFF102019),
      mutedText: Color(0xFF3E6153),
    ),
    MushafPaperStyle(
      id: 'vintage_sepia',
      name: 'ورقي عتيق (سيبيا)',
      background: Color(0xFFF4E8CE),
      textColor: Color(0xFF23180B),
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
      name: 'أسود ليلي (AMOLED)',
      background: Color(0xFF090B0A),
      textColor: Color(0xFFEBE7DE),
      mutedText: Color(0xFF9EA6A2),
      isDark: true,
    ),
  ];

  static MushafFrameStyle frameById(String id) =>
      frameStyles.firstWhere((e) => e.id == id, orElse: () => frameStyles.first);

  static MushafPaperStyle paperById(String id) =>
      paperStyles.firstWhere((e) => e.id == id, orElse: () => paperStyles.first);
}
