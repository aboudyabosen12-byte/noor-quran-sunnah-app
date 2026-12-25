import 'package:material_ui/material_ui.dart';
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

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _setTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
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
        bottomNavigationBar: NavigationBar(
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
              label: 'القرآن',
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
      ),
    );
  }
}
