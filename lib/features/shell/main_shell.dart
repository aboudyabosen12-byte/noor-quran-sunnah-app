import 'package:material_ui/material_ui.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/overlay_bridge.dart';
import '../../core/services/radio_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/dhikr_overlay_banner.dart';
import '../adhkar/adhkar_home_screen.dart';
import '../home/home_screen.dart';
import '../prayer/prayer_times_screen.dart';
import '../quran/quran_home_screen.dart';
import '../radio/radio_screen.dart';

class MainShell extends StatefulWidget {
  final SettingsController settings;

  const MainShell({super.key, required this.settings});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureServicesReadyOnLaunch();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (widget.settings.notificationsEnabled) {
        widget.settings.syncNotifications();
      }
      widget.settings.syncAzanSchedule();
    }
  }

  Future<void> _ensureServicesReadyOnLaunch() async {
    if (widget.settings.notificationsEnabled) {
      final enabled = await OverlayBridge.areNotificationsEnabled();
      if (!enabled) {
        await NotificationService.instance.requestPermissions();
      }
      await widget.settings.syncNotifications();
    }
    await widget.settings.syncAzanSchedule();
  }

  void _setTab(int i) => setState(() => _index = i.clamp(0, 4));

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final cs = Theme.of(context).colorScheme;
    final pages = [
      HomeScreen(settings: s, onNavigateTab: _setTab),
      PrayerTimesScreen(settings: s),
      RadioScreen(settings: s),
      QuranHomeScreen(settings: s),
      AdhkarHomeScreen(settings: s),
    ];

    return DhikrOverlayHost(
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: pages,
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // شريط التشغيل المصغر الموحّد (يعرض السورة أو الإذاعة المباشرة)
            ListenableBuilder(
              listenable: Listenable.merge(
                [QuranAudioService.instance, RadioService.instance],
              ),
              builder: (_, _) {
                final quran = QuranAudioService.instance;
                final radio = RadioService.instance;
                final showRadio =
                    radio.hasActive && (radio.isPlaying || radio.isBuffering || !quran.isPlaying);
                if (!showRadio && !quran.hasActive) {
                  return const SizedBox.shrink();
                }

                if (showRadio && radio.currentStation != null && _index != 2) {
                  final st = radio.currentStation!;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary,
                      border: Border(
                        top: BorderSide(color: cs.secondary, width: 1.2),
                      ),
                    ),
                    child: InkWell(
                      onTap: () => _setTab(2),
                      child: Row(
                        children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: radio.isBuffering
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    radio.isPlaying
                                        ? Icons.pause_circle_filled_rounded
                                        : Icons.play_circle_filled_rounded,
                                    color: cs.secondary,
                                    size: 32,
                                  ),
                            onPressed: radio.togglePlayPause,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  st.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const Text(
                                  'بث إذاعي مباشر • اضغط لفتح الراديو',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white70,
                              size: 20,
                            ),
                            onPressed: radio.stop,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (!quran.hasActive) return const SizedBox.shrink();
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    border: Border(
                      top: BorderSide(color: cs.secondary, width: 1.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: quran.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                quran.isPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_filled_rounded,
                                color: cs.secondary,
                                size: 32,
                              ),
                        onPressed: quran.togglePlayPause,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'سورة ${quran.currentSurahName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              '${quran.currentReciterName} • ${QuranAudioService.formatDuration(quran.position)}/${QuranAudioService.formatDuration(quran.duration)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                          size: 20,
                        ),
                        onPressed: quran.stop,
                      ),
                    ],
                  ),
                );
              },
            ),
            NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _setTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'الرئيسية',
                ),
                NavigationDestination(
                  icon: Icon(Icons.mosque_outlined),
                  selectedIcon: Icon(Icons.mosque_rounded),
                  label: 'المؤذن',
                ),
                NavigationDestination(
                  icon: Icon(Icons.radio_outlined),
                  selectedIcon: Icon(Icons.radio_rounded),
                  label: 'الراديو',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: 'المصحف',
                ),
                NavigationDestination(
                  icon: Icon(Icons.auto_awesome_outlined),
                  selectedIcon: Icon(Icons.auto_awesome_rounded),
                  label: 'الأذكار',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
