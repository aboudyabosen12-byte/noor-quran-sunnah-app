import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../services/notification_service.dart';

/// شريط ذكر عائم داخل التطبيق بخط أميري فاخر + زر (✕) + السحب لأسفل للإخفاء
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
  double _dragOffset = 0;
  late final AnimationController _anim;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));

    _sub = NotificationService.instance.inAppDhikrStream.listen(_showDhikr);
  }

  void _showDhikr(String dhikr) {
    _hideTimer?.cancel();
    setState(() {
      _activeDhikr = dhikr;
      _dragOffset = 0;
    });
    _anim.forward(from: 0);
    _hideTimer = Timer(const Duration(seconds: 12), _dismiss);
  }

  void _dismiss() {
    _hideTimer?.cancel();
    _anim.reverse().then((_) {
      if (mounted) {
        setState(() {
          _activeDhikr = null;
          _dragOffset = 0;
        });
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
    return Stack(
      children: [
        widget.child,
        if (_activeDhikr != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 14,
            left: 12,
            right: 12,
            child: SlideTransition(
              position: _slide,
              child: GestureDetector(
                onVerticalDragStart: (_) => _hideTimer?.cancel(),
                onVerticalDragUpdate: (details) {
                  setState(() {
                    _dragOffset = (_dragOffset + details.delta.dy).clamp(-20, 220);
                  });
                },
                onVerticalDragEnd: (details) {
                  final fastDown = (details.primaryVelocity ?? 0) > 400;
                  if (_dragOffset > 55 || fastDown) {
                    _dismiss();
                  } else {
                    setState(() => _dragOffset = 0);
                    _hideTimer = Timer(const Duration(seconds: 12), _dismiss);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  transform: Matrix4.translationValues(0, _dragOffset, 0),
                  child: Opacity(
                    opacity: (1.0 - (_dragOffset / 180)).clamp(0.3, 1.0),
                    child: Material(
                      elevation: 14,
                      borderRadius: BorderRadius.circular(22),
                      color: Colors.transparent,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Color(0xFF0E6E54),
                              Color(0xFF084B3A),
                              Color(0xFF052E24),
                            ],
                          ),
                          border: Border.all(
                            color: const Color(0xFFD4AF5A),
                            width: 1.6,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // مقبض السحب للأسفل
                            Container(
                              width: 40,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: const Color(0x99E5C15E),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            Row(
                              children: [
                                const Text(
                                  '✦ نور • ذكّر قلبك بالله',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFE5C15E),
                                  ),
                                ),
                                const Spacer(),
                                InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: _activeDhikr!),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('تم نسخ الذكر')),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'نسخ',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _dismiss,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(alpha: 0.22),
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _activeDhikr!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                height: 1.6,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'اسحب لأسفل للإخفاء',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white60,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
