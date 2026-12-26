import 'package:material_ui/material_ui.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/overlay_bridge.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/dhikr_overlay_banner.dart';
import '../adhkar/adhkar_home_screen.dart';
import '../hadith/hadith_home_screen.dart';
import '../home/home_screen.dart';
import '../misbaha/misbaha_screen.dart';
import '../quran/quran_home_screen.dart';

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
      _ensureNotificationsReadyOnLaunch();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.settings.notificationsEnabled) {
      widget.settings.syncNotifications();
    }
  }

  Future<void> _ensureNotificationsReadyOnLaunch() async {
    if (!widget.settings.notificationsEnabled) return;
    final enabled = await OverlayBridge.areNotificationsEnabled();
    if (!enabled) {
      await NotificationService.instance.requestPermissions();
    }
    await widget.settings.syncNotifications();
  }

  void _setTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final cs = Theme.of(context).colorScheme;
    final pages = [
      HomeScreen(settings: s, onNavigateTab: _setTab),
      QuranHomeScreen(settings: s),
      HadithHomeScreen(settings: s),
      AdhkarHomeScreen(settings: s),
      MisbahaScreen(settings: s),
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
            ListenableBuilder(
              listenable: QuranAudioService.instance,
              builder: (_, _) {
                final audio = QuranAudioService.instance;
                if (!audio.hasActive) return const SizedBox.shrink();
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
                        icon: audio.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                audio.isPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_filled_rounded,
                                color: cs.secondary,
                                size: 32,
                              ),
                        onPressed: audio.togglePlayPause,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'سورة ${audio.currentSurahName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              '${audio.currentReciterName} • ${QuranAudioService.formatDuration(audio.position)}/${QuranAudioService.formatDuration(audio.duration)}',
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
                        onPressed: audio.stop,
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
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: 'المصحف',
                ),
                NavigationDestination(
                  icon: Icon(Icons.library_books_outlined),
                  selectedIcon: Icon(Icons.library_books_rounded),
                  label: 'الأحاديث',
                ),
                NavigationDestination(
                  icon: Icon(Icons.auto_awesome_outlined),
                  selectedIcon: Icon(Icons.auto_awesome_rounded),
                  label: 'الأذكار',
                ),
                NavigationDestination(
                  icon: Icon(Icons.toll_outlined),
                  selectedIcon: Icon(Icons.toll_rounded),
                  label: 'المسبحة',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
