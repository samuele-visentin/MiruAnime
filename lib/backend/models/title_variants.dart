/// Other ways in which a site may write the title of an anime.
abstract final class TitleVariants {
  static final _season = RegExp(
    r'[\s:–-]+(?:(\d{1,2})(?:st|nd|rd|th) season\b|season (\d{1,2})\b|(ii|iii|iv|v|vi)$)',
    caseSensitive: false,
  );
  static const _roman = {'ii': 2, 'iii': 3, 'iv': 4, 'v': 5, 'vi': 6};

  /// Where the part that is often written in another way starts.
  static final _end = RegExp(r'[:–-]| (?:Final )?Season| \d');

  /// "Title 2" for "Title 2nd Season", "Title Season 2" and "Title II".
  static String? numbered(String title) {
    final match = _season.firstMatch(title);
    if (match == null || match.start == 0) return null;
    final season =
        _roman[match[3]?.toLowerCase()] ?? int.parse(match[1] ?? match[2]!);
    final name = title.substring(0, match.start);
    return season < 2 ? name : '$name $season';
  }

  /// Only the start of [title].
  static String short(String title) => title.split(_end).first.trim();

  /// What to search if there is nothing with the [titles], from the most precise.
  static List<String> of(Iterable<String> titles) => {
    ...titles.map(numbered).nonNulls,
    ...titles.map(short),
  }.difference({...titles, ''}).toList();
}
