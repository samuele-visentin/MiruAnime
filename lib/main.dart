import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/navigation/main_shell.dart';
import 'package:miru_anime/utils/no_scroll_behavior.dart';
import 'package:miru_anime/widgets/launch_animation.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (theme, _) = await (
    AppSettings.initializeTheme(),
    Future.wait([
      ObjectBox.init(),
      Anilist.session.load(),
      MyAnimeList.session.load(),
      CustomPlayer.getSetting(),
      Device.init(),
    ]),
  ).wait;
  Device.setOrientations();
  SystemChrome.setSystemUIOverlayStyle(statusBarDark);
  runApp(
    ChangeNotifierProvider<AppTheme>(
      create: (_) => AppTheme(theme),
      child: const MiruAnimeApp(),
    ),
  );
}

class MiruAnimeApp extends StatelessWidget {
  const MiruAnimeApp({super.key});

  // This widget is the root of this application
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CurrentTab(),
      child: MaterialApp(
        restorationScopeId: 'MiruAnime',
        title: 'MiruAnime',
        debugShowCheckedModeBanner: false,
        home: const MainShell(),
        // Over the dialogs that open at the start too.
        builder: (_, child) => LaunchAnimation(child: child!),
        theme: themeAppPurple,
        darkTheme: themeAppAmoled,
        themeMode: context.watch<AppTheme>().mode,
        scrollBehavior: const NoScrollBehavior(),
      ),
    );
  }
}
