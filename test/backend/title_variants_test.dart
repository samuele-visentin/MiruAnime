import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/title_variants.dart';

void main() {
  test('the season becomes a number', () {
    for (final (title, expected) in [
      ('Black Clover 2nd Season', 'Black Clover 2'),
      ('Black Clover Season 2', 'Black Clover 2'),
      ('Titolo: Season 3', 'Titolo 3'),
      ('Titolo 1st Season', 'Titolo'),
      ('Titolo II', 'Titolo 2'),
      ('Titolo 4th Season: Sottotitolo', 'Titolo 4'),
      ('Black Clover', null),
      ('Titolo Final Season', null),
      ('Season 2', null),
      ('Vivid', null),
    ]) {
      expect(TitleVariants.numbered(title), expected, reason: title);
    }
  });

  test('the most precise variants come first, and only once', () {
    expect(
      TitleVariants.of(['Black Clover 2nd Season', 'Black Clover Season 2']),
      ['Black Clover 2', 'Black Clover'],
    );
    expect(TitleVariants.of(['Titolo Final Season']), ['Titolo']);
    expect(TitleVariants.of(['Titolo']), isEmpty);
    expect(TitleVariants.of([]), isEmpty);
  });
}
