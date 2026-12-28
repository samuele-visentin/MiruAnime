// Small pages with the structure that the app expects from AnimeWorld.

/// An anime inside a tab or a list.
String item(String title, {String? href, String? image}) =>
    '''
<div class="item"><div class="inner">
  <a class="poster" href="/play/x"><img src="${image ?? 'https://img.site/x.jpg'}"></a>
  <a class="name" href="${href ?? '/play/$title.id'}"> $title </a>
</div></div>''';

String _tab(String content, {String? name}) =>
    '<div class="content" ${name == null ? '' : 'data-name="$name"'}>$content</div>';

String _ranking(String prefix) => _tab('''
<div class="item-top">
  <a class="thumb" href="/play/$prefix-1.id"><img src="https://img.site/1.jpg"></a>
  <i class="rank">1</i><a class="name" href="/play/$prefix-1.id">$prefix-1</a>
</div>
<div class="item">
  <i class="rank">2</i><img src="https://img.site/2.jpg">
  <div class="info"><a class="name" href="/play/$prefix-2.id">$prefix-2</a></div>
</div>''');

final defaultTabs = [
  _tab(item('all') + item('all') + item('all-2')),
  _tab(item('sub')),
  _tab(item('dub')),
  _tab(item('trending')),
];

final namedTabs = [
  _tab(item('trending'), name: 'trending'),
  _tab(item('all'), name: 'all'),
  _tab(item('sub'), name: 'sub'),
];

const _ranked = ['day', 'week', 'month'];

String homePage({
  List<String>? tabs,
  bool withOngoing = true,
  bool withUpcoming = true,
}) =>
    '''
<html><body>
<div id="swiper-container"><div class="items swiper-wrapper">
  <div class="item swiper-slide" style="background-image: url('https://img.site/slide.jpg');">
    <div class="info"><a class="name" href="/play/slide.id">slide</a>
      <p>La trama</p></div>
  </div>
</div></div>
<div id="main"><div class="content">
  <div class="widget hotnew">
    <div class="widget-title"><div class="title">Ultimi episodi</div></div>
    <div class="widget-body">${(tabs ?? defaultTabs).join()}</div>
  </div>
  <div class="widget simple-film-list">
    <div class="widget-title"><div class="title">Nuove aggiunte</div></div>
    <div class="widget-body">${item('added')}</div>
  </div>
  <div class="widget"><div class="widget-title"><div class="title">Altro</div></div></div>
  ${withOngoing ? '''
  <div class="widget">
    <div class="widget-title"><div class="title">Anime in corso</div></div>
    <div class="widget-body"><div class="film-list"><div class="owl-carousel">
      ${item('ongoing')}
    </div></div></div>
  </div>''' : ''}
  ${withUpcoming ? '''
  <div class="widget">
    <div class="widget-title"><div class="title">Inverno 2027</div></div>
    <div class="widget-body"><div class="film-list">${item('upcoming')}</div></div>
  </div>''' : ''}
</div></div>
<div class="widget ranking"><div class="widget-body">${_ranked.map(_ranking).join()}</div></div>
</body></html>''';

String listPage(Iterable<String> titles, {int? maxPage}) =>
    '''
<div class="film-list">${titles.map(item).join()}</div>
${maxPage == null ? '' : '<span class="total">$maxPage</span>'}''';

const _details = [
  ('Categoria', 'Anime'),
  ('Audio', '<a href="/filter?language=jp">Giapponese</a>'),
  ('Data di Uscita', '01 Gennaio 2026'),
  ('Stagione', '<a href="/filter?season=winter">Inverno 2026</a>'),
  ('Studio', '<a href="/studio/a">A</a>, <a href="/studio/b">B</a>'),
  ('Genere', '<a href="/genre/action">Azione</a>'),
  ('Voto', '8.5 / 10'),
  ('Durata', '24 min/ep'),
  ('Episodi', '12'),
  ('Stato', '<a href="/filter?status=1">Finito</a>'),
  ('Visualizzazioni', '1.234'),
];

/// Details can be left [without] a row or shown with no labels.
String animePage({
  String? without,
  bool labels = true,
  bool otherServer = true,
  Iterable<String> episodes = const ['1', '12'],
}) =>
    '''
<html><head><meta name="csrf-token" id="csrf-token" content="token"></head><body>
<div id="main"><div><div class="widget info"><div class="widget-body"><div class="row">
  <div class="info col-md-9"><h2 class="title">Titolo</h2>
    <div class="desc">Una   lunga
      storia</div>
    <div class="row"><dl>
      ${[for (final (label, value) in _details)
      if (label != without) '${labels ? '<dt>$label:</dt>' : ''}<dd>$value</dd>'].join()}
    </dl></div>
  </div>
</div></div></div></div></div>
<div id="thumbnail-watch"><img src="https://img.site/cover.jpg"></div>
<div id="player" data-anime-id="77"></div>
<a id="anilist-button" href="https://anilist.co/anime/21/"></a>
<a id="mal-button" href="https://myanimelist.net/anime/21"></a>
${otherServer ? '<div class="server" data-name="8"><a data-id="s1" data-episode-id="c1" href="/play/x/s1">1</a></div>' : ''}
<div class="server" data-name="999"><a data-id="z" href="/">1</a></div>
<div class="server" data-name="9">
  ${episodes.map((e) => '<a data-id="a$e" data-episode-id="c$e" href="/play/x/a$e">$e</a>').join()}
  <a href="/broken">13</a>
</div>
<div class="film-list">${item('simile')}</div>
<div class="related">${item('correlato')}</div>
</body></html>''';
