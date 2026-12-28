/// What the other sites know of an episode. AnimeWorld has only its number.
class EpisodeInfo {
  final String? title;
  final String? image;
  const EpisodeInfo({this.title, this.image});

  static final _placeholder = RegExp(
    r'^((episode|episodio|ep\.?) *\d*|tb[ad]|untitled)$',
    caseSensitive: false,
  );

  bool get isComplete => title != null && image != null;

  /// This one, with what it doesn't have taken from [other].
  EpisodeInfo or(EpisodeInfo? other) =>
      EpisodeInfo(title: title ?? other?.title, image: image ?? other?.image);

  /// A title as it can be shown, or null if [text] says nothing more than the
  /// number of the episode.
  static String? cleanTitle(String? text) {
    final title = text?.trim().replaceAll('`', "'") ?? '';
    return title.isEmpty || _placeholder.hasMatch(title) ? null : title;
  }
}
