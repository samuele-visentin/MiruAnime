import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/animeworld/anime_section.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:miru_anime/pages/advance_search/advance_search.dart';
import 'package:miru_anime/pages/categorie_page/categorie_page.dart';
import 'package:miru_anime/pages/generic_section/generic_page.dart';
import 'package:miru_anime/pages/genre_page/genre_page.dart';
import 'package:miru_anime/pages/home_page/home_page.dart';
import 'package:miru_anime/pages/news_page/news_page.dart';
import 'package:miru_anime/pages/search_page/search_page.dart';
import 'package:miru_anime/pages/settings_page/settings_page.dart';
import 'package:miru_anime/pages/specific_page/specific_anime.dart';
import 'package:miru_anime/pages/upcoming_page/upcoming_page.dart';
import 'package:miru_anime/pages/user_list_page/user_anime_list.dart';
import 'package:miru_anime/utils/no_scroll_behavior.dart';
import 'package:miru_anime/utils/transition.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (theme, _) = await (
    AppSettings.initializeTheme(),
    Future.wait([
      ObjectBox.init(),
      Anilist.getSetting(),
      MyAnimeList.getSetting(),
      CustomPlayer.getSetting(),
      dotenv.load(isOptional: true),
    ]),
  ).wait;
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitDown,
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(statusBarDark);
  runApp(
    ChangeNotifierProvider<AppTheme>(
      create: (_) => AppTheme(theme),
      child: const MiruAnimeApp(),
    ),
  );
}

/// The pages that can be opened by name.
final Map<String, WidgetBuilder> _routes = {
  HomePage.route: (_) => const HomePage(),
  SearchPage.route: (_) => const SearchPage(),
  SettingsPage.route: (_) => const SettingsPage(),
  GenrePage.route: (_) => const GenrePage(),
  SpecificAnimePage.randomAnimeRoute: (_) =>
      const SpecificAnimePage(isRandom: true),
  CategoriesPage.route: (_) => const CategoriesPage(),
  AdvanceSearch.route: (_) => const AdvanceSearch(),
  NewsPage.route: (_) => const NewsPage(),
  UpcomingPage.route: (_) => const UpcomingPage(),
  UserAnimeListPage.route: (_) => const UserAnimeListPage(),
  for (final section in AnimeSection.values)
    section.route: (_) =>
        GenericPage(url: section.url, name: section.name, route: section.route),
};

class MiruAnimeApp extends StatelessWidget {
  const MiruAnimeApp({super.key});

  // This widget is the root of this application
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      restorationScopeId: 'MiruAnime',
      title: 'Miru Anime',
      home: const HomePage(),
      theme: themeAppPurple,
      darkTheme: themeAppAmoled,
      themeMode: context.watch<AppTheme>().mode,
      scrollBehavior: const NoScrollBehavior(),
      onGenerateRoute: _onGenerateRoute,
    );
  }

  static Route<void>? _onGenerateRoute(RouteSettings settings) {
    final page = _routes[settings.name];
    if (page == null) return null;
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, _, _) => page(context),
      transitionsBuilder: transitionBuilder,
    );
  }
}
