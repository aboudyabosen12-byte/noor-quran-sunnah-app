import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import 'islamic_card.dart';

/// بطاقة مطور التطبيق الفاخرة: عبده هانى - 01003454792
class DeveloperCard extends StatelessWidget {
  final AppPalette palette;
  final bool showFullActions;

  const DeveloperCard({
    super.key,
    required this.palette,
    this.showFullActions = true,
  });

  Future<void> _callDeveloper(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: AppConstants.developerPhone);
    if (!await launchUrl(uri)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('رقم المطور: ${AppConstants.developerPhone}')),
        );
      }
    }
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final uri = Uri.parse(AppConstants.developerWhatsapp);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح واتساب. الرقم: ${AppConstants.developerPhone}')),
        );
      }
    }
  }

  void _copyNumber(BuildContext context) {
    Clipboard.setData(const ClipboardData(text: AppConstants.developerPhone));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ رقم المطور عبده هانى: ${AppConstants.developerPhone}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = AppTheme.metaFor(palette);

    return IslamicHeroCard(
      palette: palette,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: meta.accent, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14.2),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConstants.developerRole,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: meta.accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      AppConstants.developerName,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_rounded,
                          color: Colors.white70,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          AppConstants.developerPhone,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showFullActions) ...[
            const SizedBox(height: 16),
            const Text(
              'يسعدنا تواصلكم لتطوير التطبيق، أو الإبلاغ عن أي ملاحظات، أو طلب نسخ مخصصة. نسأل الله أن يجعل هذا العمل صدقة جارية نافعة.',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                height: 1.6,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: meta.accent,
                      foregroundColor: const Color(0xFF1A1404),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: () => _callDeveloper(context),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('اتصال', style: TextStyle(fontSize: 13.5)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _openWhatsApp(context),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text('واتساب', style: TextStyle(fontSize: 13.5)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    foregroundColor: Colors.white,
                  ),
                  tooltip: 'نسخ الرقم',
                  onPressed: () => _copyNumber(context),
                  icon: const Icon(Icons.copy_rounded, size: 19),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
