import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/comment.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/skeleton.dart';

class SliverComments extends StatefulWidget {
  final Future<List<UserComment>> Function() load;
  const SliverComments({super.key, required this.load});

  @override
  State<SliverComments> createState() => _SliverCommentsState();
}

class _SliverCommentsState extends State<SliverComments> {
  late Future<List<UserComment>> _comments = widget.load();

  void _retry() => setState(() {
    _comments = widget.load();
  });

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: context.sidePadding.copyWith(top: 16, bottom: 16),
      sliver: FutureBuilder(
        future: _comments,
        builder: (_, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SliverToBoxAdapter(child: _CommentsSkeleton());
          }
          if (snapshot.hasError) {
            return SliverToBoxAdapter(
              child: InlineError(
                message: 'Non è stato possibile caricare i commenti.',
                onRetry: _retry,
              ),
            );
          }
          final comments = snapshot.data!;
          if (comments.isEmpty) {
            return const SliverToBoxAdapter(
              child: Text('Non ci sono commenti'),
            );
          }
          return SliverList.separated(
            itemCount: comments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _Comment(
              comments[index],
              autofocus: index == 0 && FormFactor.of(context).isTv,
            ),
          );
        },
      ),
    );
  }
}

class _CommentsSkeleton extends StatelessWidget {
  const _CommentsSkeleton();

  @override
  Widget build(BuildContext context) => const Skeleton(
    child: Column(
      spacing: 12,
      children: [
        SkeletonBox(height: 130, radius: _Comment._radius),
        SkeletonBox(height: 130, radius: _Comment._radius),
        SkeletonBox(height: 130, radius: _Comment._radius),
      ],
    ),
  );
}

/// An error that concerns only a part of the page.
class InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const InlineError({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      Text(message, style: context.texts.bodyMedium),
      AppButton(label: 'Riprova', icon: Icons.refresh_rounded, onTap: onRetry),
    ],
  );
}

/// The whole comment can be pressed, so that a remote control can scroll them.
class _Comment extends StatelessWidget {
  static const _radius = 16.0;

  final UserComment comment;
  final bool autofocus;
  const _Comment(this.comment, {required this.autofocus});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final muted = texts.bodySmall!.copyWith(color: colors.onSurfaceVariant);
    return Pressable.outlined(
      onTap: () =>
          openPage(context, ViewImage(url: comment.image, title: comment.name)),
      autofocus: autofocus,
      radius: _radius,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: colors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: 12,
              children: [
                CoverImage(
                  url: comment.image,
                  width: 40,
                  height: 40,
                  radius: 20,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texts.titleMedium,
                      ),
                      Text(comment.time, style: muted),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(comment.text, style: texts.bodyMedium),
          ],
        ),
      ),
    );
  }
}
