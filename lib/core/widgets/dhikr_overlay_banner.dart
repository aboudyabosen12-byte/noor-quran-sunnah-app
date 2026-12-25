import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

/// شريط عائم أنيق يظهر أعلى شاشة التطبيق عند ورود تنبيه ذكر
class DhikrOverlayHost extends StatefulWidget {
  final Widget child;

  const DhikrOverlayHost({super.key, required this.child});

  @override
  State<DhikrOverlayHost> createState() => _DhikrOverlayHostState();
}

class _DhikrOverlayHostState extends State<DhikrOverlayHost>
    with SingleTickerProviderStateMixin {
  StreamSubscription<String>? _sub;
  String? _activeDhikr;
  Timer? _hideTimer;
  late final AnimationController _anim;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));

    _sub = NotificationService.instance.inAppDhikrStream.listen(_showDhikr);
  }

  void _showDhikr(String dhikr) {
    _hideTimer?.cancel();
    setState(() => _activeDhikr = dhikr);
    _anim.forward(from: 0);
    _hideTimer = Timer(const Duration(seconds: 7), _dismiss);
  }

  void _dismiss() {
    _hideTimer?.cancel();
    _anim.reverse().then((_) {
      if (mounted) {
        setState(() => _activeDhikr = null);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _hideTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Stack(
      children: [
        widget.child,
        if (_activeDhikr != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 14,
            right: 14,
            child: SlideTransition(
              position: _slide,
              child: Material(
                elevation: 12,
                borderRadius: BorderRadius.circular(20),
                color: cs.primary,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: cs.secondary.withValues(alpha: 0.7),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: cs.secondary.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: cs.secondary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'ذكّر قلبك بالله',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: cs.secondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _activeDhikr!,
                              style: AppTheme.naskhStyle(
                                context,
                                size: 17,
                                height: 1.5,
                                color: Colors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'نسخ الذكر',
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: _activeDhikr!),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ الذكر')),
                          );
                        },
                        icon: const Icon(
                          Icons.copy_rounded,
                          color: Colors.white70,
                          size: 19,
                        ),
                      ),
                      IconButton(
                        tooltip: 'إغلاق',
                        onPressed: _dismiss,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
