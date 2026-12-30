import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/anime_section.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/list_filters.dart';
import 'package:miru_anime/pages/explore_page/genre.dart';

const _search = AnimeWorldEndPoints.advanceSearch;

void main() {
  List<String> labels(ListFilters filters) =>
      filters.all.map((filter) => filter.label).toList();

  void choose(ListFilters filters, String filter, String option) {
    final found = filters.all.singleWhere((item) => item.label == filter);
    found.select({
      ...found.selected.where((_) => !found.singleChoice),
      found.options.singleWhere((item) => item.label == option),
    });
  }

  test('a list is loaded as it is until a filter is chosen', () {
    final filters = ListFilters.of(AnimeSection.ongoing.url)!;
    expect(filters.url, isNull);
    expect(filters.activeCount, 0);
    expect(labels(filters), isNot(contains('Stato')));

    choose(filters, 'Sottotitoli', 'Doppiato');
    expect(filters.activeCount, 1);
    expect(filters.url, '$_search&status=0&sort=1&dub=1&page=');

    filters.reset();
    expect(filters.url, isNull);
  });

  test('the order counts as a filter only if it changes', () {
    final filters = ListFilters.of(AnimeSection.ongoing.url)!;
    choose(filters, 'Ordine', 'Alfabetico A-Z');
    expect(filters.activeCount, 1);
    choose(filters, 'Ordine', 'Ultime aggiunte');
    expect(filters.activeCount, 0);
  });

  test('the new anime stay in their order', () {
    final filters = ListFilters.of(AnimeSection.newAdded.url)!;
    expect(labels(filters), isNot(contains('Ordine')));
    choose(filters, 'Tipo', 'Film');
    expect(filters.url, '$_search&sort=1&type=4&page=');
  });

  test('every category hides its own type', () {
    for (final section in [
      AnimeSection.anime,
      AnimeSection.movie,
      AnimeSection.ova,
      AnimeSection.ona,
      AnimeSection.special,
      AnimeSection.music,
    ]) {
      final filters = ListFilters.of(section.url)!;
      expect(labels(filters), isNot(contains('Tipo')), reason: section.name);
    }
  });

  test('a genre is narrowed by the others', () {
    final action = Genre.values.singleWhere((genre) => genre.name == 'Azione');
    final filters = ListFilters.of(action.url)!;
    final genres = filters.all.first.options.map((option) => option.label);
    expect(genres, isNot(contains('Azione')));
    expect(genres, isNot(contains('Mode: AND')));

    choose(filters, 'Generi', 'Commedia');
    expect(filters.url, '$_search&genre=1&genre_mode=and&genre=4&sort=0&page=');
  });

  test('a season keeps the types of its page', () {
    final filters = ListFilters.of(
      '${AnimeWorldEndPoints.upcoming}2027/winter',
    )!;
    expect(labels(filters), ['Generi', 'Sottotitoli', 'Audio', 'Studio']);
    choose(filters, 'Sottotitoli', 'Subbato');
    expect(filters.url, '$_search&year=2027&season=winter&dub=0&page=');
  });

  test('a search can be narrowed by what it does not have', () {
    final filters = ListFilters.of(
      '$_search&genre=1&genre=4&studio=East%20Fish%20Studio&sort=2&page=',
    )!;
    expect(labels(filters), [
      'Anno',
      'Stato',
      'Ordine',
      'Stagione',
      'Sottotitoli',
      'Audio',
      'Tipo',
    ]);
    expect(filters.url, isNull);
    choose(filters, 'Anno', '2020');
    expect(
      filters.url,
      '$_search&genre=1&genre=4&studio=East%20Fish%20Studio'
      '&year=2020&sort=2&page=',
    );
  });

  test('the last episodes are filtered by the app', () {
    final filters = ListFilters.of(AnimeSection.last.url)!;
    final sub = Anime(thumbnail: '', title: 'a', link: '');
    final dub = Anime(thumbnail: '', title: 'b', link: '', isDubbed: true);
    expect([sub, dub].where(filters.accepts), [sub, dub]);

    choose(filters, 'Sottotitoli', 'Doppiato');
    expect(filters.url, isNull);
    expect([sub, dub].where(filters.accepts), [dub]);

    choose(filters, 'Sottotitoli', 'Subbato');
    expect([sub, dub].where(filters.accepts), [sub, dub]);
  });

  test('an unknown list has no filters', () {
    expect(ListFilters.of('${AnimeWorldEndPoints.sitePrefixS}altro'), isNull);
    expect(
      ListFilters.of('${AnimeWorldEndPoints.sitePrefixS}genre/altro?page='),
      isNull,
    );
  });
}
