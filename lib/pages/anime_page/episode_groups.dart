import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/episode_groups.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// Shows the episodes of a group at a time, if the anime has many.
///
/// It starts from the group of the next episode to watch.
class SliverEpisodeGroups extends StatefulWidget {
  final AnimeDetails details;

  /// Shows some of the episodes, in a sliver.
  final Widget Function(List<AnimeWorldEpisode> episodes) builder;
  const SliverEpisodeGroups({
    super.key,
    required this.details,
    required this.builder,
  });

  @override
  State<SliverEpisodeGroups> createState() => _SliverEpisodeGroupsState();
}

class _SliverEpisodeGroupsState extends State<SliverEpisodeGroups> {
  /// The group chosen by the user, until the next episode changes.
  int? _chosen;
  AnimeWorldEpisode? _next;

  @override
  Widget build(BuildContext context) {
    final next = widget.details.nextToWatch;
    if (next != _next) {
      _next = next;
      _chosen = null;
    }
    final groups = groupEpisodes(widget.details.episodes);
    if (groups.length < 2) return widget.builder(widget.details.episodes);

    final selected = min(
      _chosen ??
          max(0, groups.indexWhere((group) => group.episodes.contains(next))),
      groups.length - 1,
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _GroupPicker(
              labels: [for (final group in groups) group.label],
              selected: selected,
              onSelected: (index) => setState(() => _chosen = index),
            ),
          ),
        ),
        widget.builder(groups[selected].episodes),
      ],
    );
  }
}

/// The groups in a row that scrolls, with the selected one in view.
class _GroupPicker extends StatefulWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  const _GroupPicker({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  @override
  State<_GroupPicker> createState() => _GroupPickerState();
}

class _GroupPickerState extends State<_GroupPicker> {
  static const _extent = 112.0;
  static const _gap = 8.0;
  static const _radius = 12.0;

  late final _controller = ScrollController(
    initialScrollOffset: _offsetOf(widget.selected),
  );

  /// The one before stays in view, to show that there are others.
  static double _offsetOf(int index) => max(0, (index - 0.5) * _extent);

  @override
  void didUpdateWidget(_GroupPicker old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.animateTo(
        min(_offsetOf(widget.selected), _controller.position.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: ListView.builder(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      itemExtent: _extent,
      itemCount: widget.labels.length,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(right: _gap),
        child: _group(context, index),
      ),
    ),
  );

  Widget _group(BuildContext context, int index) {
    final colors = context.colors;
    final isSelected = index == widget.selected;
    return Pressable.outlined(
      onTap: () => widget.onSelected(index),
      isSelected: isSelected,
      radius: _radius,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.inverseSurface : colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: colors.outline),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.labels[index],
            style: context.texts.titleSmall!.copyWith(
              color: isSelected ? colors.onInverseSurface : colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
