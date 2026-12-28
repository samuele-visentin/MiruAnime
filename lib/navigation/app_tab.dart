import 'package:material_ui/material_ui.dart';

/// The main pages of the app.
enum AppTab {
  home('Home', Icons.home_outlined, Icons.home_rounded),
  explore('Esplora', Icons.search_rounded, Icons.search_rounded),
  list('La mia lista', Icons.bookmark_border_rounded, Icons.bookmark_rounded),
  settings('Opzioni', Icons.tune_rounded, Icons.tune_rounded);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const AppTab(this.label, this.icon, this.selectedIcon);
}

/// The main page shown now.
class CurrentTab extends ValueNotifier<AppTab> {
  CurrentTab() : super(AppTab.home);
}

/// Opens a main page, closing those opened above it.
void openTab(BuildContext context, CurrentTab current, AppTab tab) {
  Navigator.of(context).popUntil((route) => route.isFirst);
  current.value = tab;
}
