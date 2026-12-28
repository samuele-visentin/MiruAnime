import 'dart:io';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/settings_page/data_settings.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/segmented_tabs.dart';
import 'package:provider/provider.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  var _player = CustomPlayer.player;

  /// Makes the accounts read again if they are connected.
  var _resets = 0;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final isPhone = FormFactor.of(context).isPhone;
    return PageLayout(
      title: 'Opzioni',
      builder: (context) => ListView(
        padding: context.pagePadding,
        children: [
          _Setting(
            title: 'Tema',
            description: 'I colori di tutta l\'app.',
            child: SegmentedTabs(
              options: const [TypeTheme.purple, TypeTheme.amoled],
              labelOf: (type) =>
                  type == TypeTheme.amoled ? 'Nero AMOLED' : 'Viola',
              selected: theme.type == TypeTheme.amoled
                  ? TypeTheme.amoled
                  : TypeTheme.purple,
              onSelected: (type) => theme.setTheme = type,
              expanded: isPhone,
            ),
          ),
          _Setting(
            title: 'App esterna per i video',
            description:
                'Con il browser gli episodi si aprono qui, e lui resta '
                'un\'alternativa. Con un\'altra app si aprono subito lì.',
            child: SegmentedTabs(
              options: [
                for (final player in Player.values)
                  if (player != Player.infuse || Platform.isIOS) player,
              ],
              labelOf: (player) => player.label,
              selected: _player,
              onSelected: (player) {
                setState(() => _player = player);
                CustomPlayer.saveSetting(player);
              },
              expanded: isPhone,
            ),
          ),
          _AccountSetting(
            key: ValueKey('AniList$_resets'),
            name: 'AniList',
            logo: 'assets/images/AniList_logo.png',
            isLogged: () => Anilist.isLogged,
            logIn: () => Anilist.session.logIn(),
            logOut: () => Anilist.session.logOut(),
          ),
          _AccountSetting(
            key: ValueKey('MyAnimeList$_resets'),
            name: 'MyAnimeList',
            logo: 'assets/images/MyAnimeList_Logo.png',
            isLogged: () => MyAnimeList.isLogged,
            logIn: () => MyAnimeList.session.logIn(),
            logOut: () => MyAnimeList.session.logOut(),
          ),
          const SizedBox(height: 4),
          Text(
            'Quando guardi un episodio di un anime, il progresso si aggiorna '
            'anche sugli account collegati.',
            style: context.texts.bodySmall!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 26),
          DataSettings(
            onReset: () {
              theme.setTheme = TypeTheme.values.first;
              if (!mounted) return;
              setState(() {
                _player = CustomPlayer.player;
                _resets++;
              });
            },
          ),
        ],
      ),
    );
  }
}

/// A setting with its control below, or at the side if there is space.
class _Setting extends StatelessWidget {
  final String title;
  final String description;
  final Widget child;
  const _Setting({
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: texts.titleLarge),
        Text(
          description,
          style: texts.bodySmall!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: FormFactor.of(context).isPhone
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [text, child],
            )
          : Row(
              spacing: 24,
              children: [
                Expanded(child: text),
                child,
              ],
            ),
    );
  }
}

class _AccountSetting extends StatefulWidget {
  final String name;
  final String logo;
  final bool Function() isLogged;
  final Future<void> Function() logIn;
  final void Function() logOut;

  const _AccountSetting({
    super.key,
    required this.name,
    required this.logo,
    required this.isLogged,
    required this.logIn,
    required this.logOut,
  });

  @override
  State<_AccountSetting> createState() => _AccountSettingState();
}

class _AccountSettingState extends State<_AccountSetting> {
  late bool _isLogged = widget.isLogged();

  Future<void> _logIn() async {
    try {
      await widget.logIn();
    } catch (error) {
      Fluttertoast.showToast(
        msg: error is AccountException
            ? error.message
            : 'Accesso a ${widget.name} non riuscito',
        toastLength: Toast.LENGTH_LONG,
      );
      return;
    }
    if (mounted) setState(() => _isLogged = true);
  }

  void _logOut() {
    widget.logOut();
    setState(() => _isLogged = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        spacing: 14,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(widget.logo, width: 40, height: 40),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.name, style: texts.titleMedium),
                Text(
                  _isLogged ? 'Collegato' : 'Non collegato',
                  style: texts.bodySmall!.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AppButton(
            label: _isLogged ? 'Esci' : 'Accedi',
            style: AppButtonStyle.light,
            onTap: _isLogged ? _logOut : _logIn,
          ),
        ],
      ),
    );
  }
}
