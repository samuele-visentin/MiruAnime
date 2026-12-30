import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/app_data.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/utils/platform.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:provider/provider.dart';

/// Removes what the app keeps on the device.
class DataSettings extends StatefulWidget {
  final AppData data;

  /// Called after everything has been removed.
  final VoidCallback onReset;
  const DataSettings({
    super.key,
    this.data = const AppData(),
    required this.onReset,
  });

  @override
  State<DataSettings> createState() => _DataSettingsState();
}

class _DataSettingsState extends State<DataSettings> {
  late final CurrentTab _tab = context.read<CurrentTab>();

  /// The bytes of the cache, or null until they are known.
  int? _size;
  bool _isUnknown = false;

  /// To ignore a count that was overtaken by another one.
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _tab.addListener(_onTabChanged);
    _measure();
  }

  @override
  void dispose() {
    _tab.removeListener(_onTabChanged);
    super.dispose();
  }

  /// This page stays alive under the others, while they download images.
  void _onTabChanged() {
    if (_tab.value == AppTab.settings) _measure();
  }

  Future<void> _measure() async {
    final count = ++_count;
    int? size;
    try {
      size = await widget.data.cacheSize();
    } catch (_) {
      // Only the number is missing.
    }
    if (!mounted || count != _count) return;
    setState(() {
      _size = size;
      _isUnknown = size == null;
    });
  }

  /// Like "34,2 MB".
  static String _megabytes(int bytes) {
    final value = bytes / (1024 * 1024);
    if (bytes > 0 && value < 0.1) return 'meno di 0,1 MB';
    final text = value.toStringAsFixed(value >= 100 || bytes == 0 ? 0 : 1);
    return '${text.replaceAll('.', ',')} MB';
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    try {
      await action();
    } catch (_) {
      await _show('Operazione non riuscita. Riprova.');
      return;
    } finally {
      _measure();
    }
    await _show(done);
  }

  void _clearCache() {
    final size = _size ?? 0;
    _run(
      widget.data.clearTemporary,
      size == 0 ? 'Cache svuotata' : 'Cache svuotata: ${_megabytes(size)}',
    );
  }

  static Future<void> _show(String message) =>
      Fluttertoast.showToast(msg: message, toastLength: Toast.LENGTH_LONG);

  void _confirmReset(BuildContext context) => showAppDialog<void>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: 'Rimuovere tutto?',
      closeLabel: 'Annulla',
      autofocusClose: true,
      message:
          'Da questo dispositivo vengono eliminati:\n'
          '• la tua lista di anime\n'
          '• gli episodi visti e il punto in cui li hai lasciati\n'
          '• l\'accesso ad AniList e MyAnimeList\n'
          '• le opzioni, tema compreso\n'
          '• le immagini e i dati temporanei\n\n'
          'Non si può annullare. Le tue liste sui siti di AniList e '
          'MyAnimeList non cambiano.',
      options: [
        DialogOption(
          // Short enough on iOS to be next to the other button.
          label: context.isIOS ? 'Rimuovi' : 'Sì, rimuovi tutto',
          icon: Icons.delete_forever_rounded,
          isDestructive: true,
          onTap: () {
            Navigator.of(dialogContext).pop();
            _run(() async {
              await widget.data.clearAll();
              widget.onReset();
            }, 'Tutti i dati sono stati rimossi');
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Dati sul dispositivo', style: context.texts.titleLarge),
      const SizedBox(height: 12),
      _DataCard(
        icon: Icons.photo_library_outlined,
        title: 'Cache',
        value: switch (_size) {
          final size? => _megabytes(size),
          null => _isUnknown ? null : 'Calcolo…',
        },
        description:
            'Immagini già scaricate, anime delle tue liste online già trovati '
            'e ultimi episodi visti degli anime che non hai in lista. Le '
            'immagini si riscaricano quando servono.',
        action: 'Svuota cache',
        onTap: _clearCache,
      ),
      const SizedBox(height: 12),
      _DataCard(
        icon: Icons.delete_forever_outlined,
        title: 'Tutti i dati',
        description:
            'La tua lista, gli episodi visti, gli accessi, le opzioni e la '
            'cache. L\'app torna come appena installata.',
        action: 'Rimuovi tutto',
        onTap: () => _confirmReset(context),
      ),
    ],
  );
}

/// Something that the app keeps, with the button to remove it: below on phones, at the
/// side if there is space.
class _DataCard extends StatelessWidget {
  final IconData icon;
  final String title;

  /// How much space it takes.
  final String? value;
  final String description;
  final String action;
  final VoidCallback onTap;
  const _DataCard({
    required this.icon,
    required this.title,
    this.value,
    required this.description,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final isPhone = FormFactor.of(context).isPhone;
    final button = AppButton(label: action, onTap: onTap);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 12,
          children: [
            Icon(icon, size: 22, color: colors.secondary),
            Expanded(child: Text(title, style: texts.titleMedium)),
            if (value case final value?)
              Text(
                value,
                style: texts.titleMedium!.copyWith(color: colors.secondary),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          description,
          style: texts.bodySmall!.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: isPhone
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [text, button],
            )
          : Row(
              spacing: 24,
              children: [
                Expanded(child: text),
                button,
              ],
            ),
    );
  }
}
