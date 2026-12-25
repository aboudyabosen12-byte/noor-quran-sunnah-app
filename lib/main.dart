import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'core/constants/app_constants.dart';
import 'core/services/notification_service.dart';
import 'core/services/settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.initialize();
  final settings = SettingsController();
  await settings.load();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  runApp(NoorIslamicApp(settings: settings));
}

class NoorIslamicApp extends StatelessWidget {
  final SettingsController settings;

  const NoorIslamicApp({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: settings.themeMode,
          theme: AppTheme.buildTheme(settings.palette, Brightness.light),
          darkTheme: AppTheme.buildTheme(settings.palette, Brightness.dark),
          home: MainShell(settings: settings),
        );
      },
    );
  }
}
