import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';

/// صفحة سياسة الخصوصية والأذونات (متطلب أساسي للنشر على متجر Google Play)
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('سياسة الخصوصية والأذونات'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            color: cs.primaryContainer.withValues(alpha: 0.45),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_user_rounded, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'التزام كامل بخصوصية المستخدم',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'تطبيق «نور القرآن والسنة» لا يجمع أي بيانات شخصية، ولا يتتبّع المستخدم، ولا يحتوي على إعلانات، ولا يشارك أي معلومات مع أي طرف ثالث. تُحفظ جميع التفضيلات والمفضلات وختمة القرآن والسبحة محلياً على جهازك فقط.',
                    style: TextStyle(fontSize: 13.5, height: 1.7),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const _PolicySection(
            icon: Icons.layers_rounded,
            title: 'إذن الظهور فوق التطبيقات الأخرى',
            body:
                'يُستخدم فقط عند تفعيلك لخيار بطاقة الذكر العائمة لعرض الأذكار القصيرة بخط عربي واضح أثناء استخدامك للهاتف مع زر إغلاق فوري (✕) وإمكانية السحب للإخفاء.',
          ),
          const _PolicySection(
            icon: Icons.lock_clock_rounded,
            title: 'إذن العرض على شاشة القفل (Full-Screen Intent)',
            body:
                'يُستخدم فقط عندما يحين وقت الذكر وهاتفك مقفول أو الشاشة مطفأة لعرض بطاقة الذكر بوضوح فوق شاشة القفل مع إمكانية إغلاقها فوراً.',
          ),
          const _PolicySection(
            icon: Icons.notifications_active_rounded,
            title: 'الإشعارات والمنبّه الدقيق والخدمة الصامتة',
            body:
                'تُستخدم لجدولة تنبيهات الأذكار في الفترات التي يحددها المستخدم نفسه بدقة، وضمان عدم إيقاف التذكير من أنظمة توفير الطاقة على هواتف سامسونج وشاومي وغيرها.',
          ),
          const _PolicySection(
            icon: Icons.wifi_rounded,
            title: 'الاتصال بالإنترنت',
            body:
                'المصحف الشريف (QCF4)، التفسير الميسر، الأذكار، الرقية، المسبحة، ومواقيت الصلاة والتقويم الهجري تعمل جميعها بدون إنترنت. يُستخدم الإنترنت فقط عند تشغيل التلاوة الصوتية أو تحميل التفاسير الإضافية أو مكتبات الحديث الموسعة.',
          ),
          const _PolicySection(
            icon: Icons.storage_rounded,
            title: 'التخزين المحلي وحذف البيانات',
            body:
                'جميع الإعدادات والإشارات المرجعية وتقدم الختمة والمسبحة محفوظة على جهازك ويمكنك مسح الذاكرة المؤقتة في أي وقت من شاشة الإعدادات أو عبر حذف بيانات التطبيق.',
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'لأي استفسار أو طلب دعم بخصوص الخصوصية:\nالمطور: ${AppConstants.developerName}\nهاتف / واتساب: ${AppConstants.developerPhone}\nآخر تحديث: الإصدار ${AppConstants.appVersion}',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.75,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _PolicySection({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: cs.primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 12.8,
                        height: 1.65,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
