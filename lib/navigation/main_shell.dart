import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/navigation/bottom_bar.dart';
import 'package:miru_anime/navigation/side_bar.dart';
import 'package:miru_anime/pages/explore_page/explore_page.dart';
import 'package:miru_anime/pages/home_page/home_page.dart';
import 'package:miru_anime/pages/settings_page/settings_page.dart';
import 'package:miru_anime/pages/user_list_page/user_list_page.dart';
import 'package:provider/provider.dart';

/// The main pages of the app, with the bar to move among them.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// Keeps the pages when the layout changes, e.g. when a foldable is opened.
  final _pagesKey = GlobalKey();

  /// The pages are created only when they are opened, and then kept.
  final _opened = <AppTab>{};

  static Widget _pageOf(AppTab tab) => switch (tab) {
    AppTab.home => const HomePage(),
    AppTab.explore => const ExplorePage(),
    AppTab.list => const UserListPage(),
    AppTab.settings => const SettingsPage(),
  };

  @override
  Widget build(BuildContext context) {
    final current = context.watch<CurrentTab>();
    _opened.add(current.value);
    final pages = IndexedStack(
      key: _pagesKey,
      index: current.value.index,
      sizing: StackFit.expand,
      children: [
        for (final tab in AppTab.values)
          ExcludeFocus(
            excluding: tab != current.value,
            child: _opened.contains(tab)
                ? _pageOf(tab)
                : const SizedBox.shrink(),
          ),
      ],
    );
    return PopScope(
      canPop: current.value == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) current.value = AppTab.home;
      },
      child: Scaffold(
        // The bar has to stay under the keyboard.
        resizeToAvoidBottomInset: false,
        body: FormFactor.of(context).isPhone
            ? _withBottomBar(context, pages)
            : WithSideBar(child: pages),
      ),
    );
  }

  Widget _withBottomBar(BuildContext context, Widget pages) {
    final media = MediaQuery.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(
                bottom: AppBottomBar.spaceOf(context),
              ),
            ),
            child: pages,
          ),
        ),
        const Positioned(left: 0, right: 0, bottom: 0, child: AppBottomBar()),
      ],
    );
  }
}
