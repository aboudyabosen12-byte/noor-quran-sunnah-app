import 'package:material_ui/material_ui.dart';

enum AppPalette {
  emeraldGold,
  mushafIvory,
  obsidianNight,
  royalSapphire,
}

class PaletteMetadata {
  final AppPalette id;
  final String name;
  final String subtitle;
  final Color primary;
  final Color accent;
  final Color darkSurface;
  final Color lightSurface;

  const PaletteMetadata({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.primary,
    required this.accent,
    required this.darkSurface,
    required this.lightSurface,
  });
}

class AppTheme {
  AppTheme._();

  static const List<PaletteMetadata> palettes = [
    PaletteMetadata(
      id: AppPalette.emeraldGold,
      name: 'الزمردي والذهبي الفاخر',
      subtitle: 'هوية إسلامية ملكية مريحة للعين',
      primary: Color(0xFF0B5D47),
      accent: Color(0xFFC9A24B),
      darkSurface: Color(0xFF091A15),
      lightSurface: Color(0xFFF6F7F2),
    ),
    PaletteMetadata(
      id: AppPalette.mushafIvory,
      name: 'المصحف العاجي الكلاسيكي',
      subtitle: 'طراز المصحف الشريف الدافئ للقراءة الطويلة',
      primary: Color(0xFF6B4F2B),
      accent: Color(0xFFB5893D),
      darkSurface: Color(0xFF1B1610),
      lightSurface: Color(0xFFFBF6EA),
    ),
    PaletteMetadata(
      id: AppPalette.obsidianNight,
      name: 'الليلي العميق (أوبسيديان)',
      subtitle: 'أقصى راحة للقراءة في الظلام',
      primary: Color(0xFF16A07B),
      accent: Color(0xFFD9B662),
      darkSurface: Color(0xFF0A0F0E),
      lightSurface: Color(0xFFF0F4F3),
    ),
    PaletteMetadata(
      id: AppPalette.royalSapphire,
      name: 'الأزرق الملكي الهادئ',
      subtitle: 'أناقة عصرية بدرجات النيلي والذهب',
      primary: Color(0xFF17456E),
      accent: Color(0xFFC8A04A),
      darkSurface: Color(0xFF0B1420),
      lightSurface: Color(0xFFF3F6FA),
    ),
  ];

  static PaletteMetadata metaFor(AppPalette palette) =>
      palettes.firstWhere((p) => p.id == palette, orElse: () => palettes.first);

  static ThemeData buildTheme(AppPalette palette, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final meta = metaFor(palette);

    final primary = isDark
        ? Color.lerp(meta.primary, const Color(0xFF6EE7B7),
            palette == AppPalette.mushafIvory ? 0.15 : 0.28)!
        : meta.primary;
    final secondary = meta.accent;

    final scaffoldBg = isDark ? meta.darkSurface : meta.lightSurface;
    final surface = isDark
        ? Color.lerp(meta.darkSurface, Colors.white, 0.06)!
        : Colors.white;
    final surfaceContainerHighest = isDark
        ? Color.lerp(meta.darkSurface, Colors.white, 0.11)!
        : Color.lerp(meta.lightSurface, meta.primary, 0.08)!;
    final onSurface =
        isDark ? const Color(0xFFF2EFE9) : const Color(0xFF1A221F);
    final outline = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : meta.primary.withValues(alpha: 0.14);

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? const Color(0xFF052019) : Colors.white,
      primaryContainer: isDark
          ? meta.primary.withValues(alpha: 0.45)
          : meta.primary.withValues(alpha: 0.10),
      onPrimaryContainer: isDark ? const Color(0xFFE7F7F1) : meta.primary,
      secondary: secondary,
      onSecondary: const Color(0xFF1F1604),
      secondaryContainer: isDark
          ? secondary.withValues(alpha: 0.22)
          : secondary.withValues(alpha: 0.16),
      onSecondaryContainer: isDark ? const Color(0xFFF6E3B0) : const Color(0xFF5D430E),
      tertiary: isDark ? const Color(0xFF81C7B1) : const Color(0xFF2F6F5E),
      onTertiary: Colors.white,
      error: isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      onError: isDark ? const Color(0xFF3E0A06) : Colors.white,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerHighest: surfaceContainerHighest,
      onSurfaceVariant: onSurface.withValues(alpha: 0.72),
      outline: outline,
      outlineVariant: outline.withValues(alpha: 0.55),
    );

    final baseText = ThemeData(brightness: brightness).textTheme.apply(
          fontFamily: 'Cairo',
          bodyColor: onSurface,
          displayColor: onSurface,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Cairo',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: baseText.copyWith(
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(height: 1.55),
        bodyMedium: baseText.bodyMedium?.copyWith(height: 1.5),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: outline),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: meta.primary.withValues(alpha: isDark ? 0.35 : 0.14),
        surfaceTintColor: Colors.transparent,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? (isDark ? secondary : meta.primary) : onSurface.withValues(alpha: 0.65),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? (isDark ? secondary : meta.primary) : onSurface.withValues(alpha: 0.62),
            size: selected ? 25 : 23,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceContainerHighest,
        selectedColor: meta.primary,
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: meta.primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: outline, thickness: 1),
    );
  }

  /// خط مصحف المدينة الشريف الرسمي (مجمع الملك فهد) للآيات القرآنية
  static TextStyle quranStyle(BuildContext context, {double size = 24, Color? color, FontWeight weight = FontWeight.w400}) {
    final cs = Theme.of(context).colorScheme;
    return TextStyle(
      fontFamily: 'UthmanicHafs',
      fontSize: size,
      height: 2.0,
      color: color ?? cs.onSurface,
      fontWeight: weight,
    );
  }

  /// خط النسخ الكلاسيكي للأحاديث والأدعية والأذكار
  static TextStyle naskhStyle(BuildContext context, {double size = 20, Color? color, double height = 1.9, FontWeight weight = FontWeight.w400}) {
    final cs = Theme.of(context).colorScheme;
    return TextStyle(
      fontFamily: 'Amiri',
      fontSize: size,
      height: height,
      color: color ?? cs.onSurface,
      fontWeight: weight,
    );
  }
}
