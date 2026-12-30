/// Filters accepted by the "advanced search" page of AnimeWorld.
library;

/// A single choice of a filter, e.g. the genre "Azione".
class FilterOption {
  final String label;

  /// Query string fragment sent to the site when the option is selected.
  final String query;
  bool selected;

  FilterOption(this.label, this.query, {this.selected = false});
}

/// A group of options, e.g. all the genres.
class SearchFilter {
  final String label;
  final List<FilterOption> options;

  /// Whether at most one option can be selected at a time.
  final bool singleChoice;

  SearchFilter(this.label, this.options, {this.singleChoice = false});

  /// The name that the site gives to the filter. The first option can be about
  /// how to combine the others.
  String get name => options.last.query.substring(1).split('=').first;

  Iterable<FilterOption> get selected =>
      options.where((option) => option.selected);

  /// Selects [selection] and nothing else.
  void select(Set<FilterOption> selection) {
    for (final option in options) {
      option.selected = selection.contains(option);
    }
  }
}

/// The state of all the filters of the advanced search.
class AnimeWorldFilters {
  final genres = SearchFilter('Generi', _genres());
  final years = SearchFilter('Anno', _years());
  final status = SearchFilter('Stato', _status(), singleChoice: true);
  final order = SearchFilter('Ordine', _order(), singleChoice: true);
  final seasons = SearchFilter('Stagione', _seasons());
  final subtitles = SearchFilter('Sottotitoli', _subtitles());
  final sounds = SearchFilter('Audio', _sounds());
  final types = SearchFilter('Tipo', _types());
  final studios = SearchFilter('Studio', _studios());

  late final List<SearchFilter> all = [
    genres,
    years,
    status,
    order,
    seasons,
    subtitles,
    sounds,
    types,
    studios,
  ];

  /// The query string for the selected options, e.g. `&genre=1&sort=0`.
  String get query => all
      .expand((filter) => filter.selected)
      .map((option) => option.query)
      .join();

  void reset() {
    for (final filter in all) {
      filter.select({});
    }
    order.select({order.options.first});
  }
}

const _firstYear = 1990;

/// From next year, since some releases are announced early, to [_firstYear].
List<FilterOption> _years() => [
  for (var year = DateTime.now().year + 1; year >= _firstYear; year--)
    FilterOption('$year', '&year=$year'),
];

/// In alphabetical order, after how to combine them.
List<FilterOption> _genres() => [
  FilterOption('Mode: AND', '&genre_mode=and'),
  FilterOption('Arti Marziali', '&genre=3'),
  FilterOption('Automobilistico', '&genre=48'),
  FilterOption('Avventura', '&genre=2'),
  FilterOption('Azione', '&genre=1'),
  FilterOption('Commedia', '&genre=4'),
  FilterOption('Demenziale', '&genre=5'),
  FilterOption('Demoni', '&genre=6'),
  FilterOption('Drammatico', '&genre=7'),
  FilterOption('Ecchi', '&genre=8'),
  FilterOption('Fantascienza', '&genre=28'),
  FilterOption('Fantasy', '&genre=9'),
  FilterOption('Gioco', '&genre=10'),
  FilterOption('Harem', '&genre=11'),
  FilterOption('Hentai', '&genre=43'),
  FilterOption('Horror', '&genre=13'),
  FilterOption('Josei', '&genre=14'),
  FilterOption('Kids', '&genre=47'),
  FilterOption('Magico', '&genre=16'),
  FilterOption('Mecha', '&genre=18'),
  FilterOption('Militare', '&genre=19'),
  FilterOption('Mistero', '&genre=21'),
  FilterOption('Musical', '&genre=20'),
  FilterOption('Parodia', '&genre=22'),
  FilterOption('Poliziesco', '&genre=23'),
  FilterOption('Psicologico', '&genre=24'),
  FilterOption('Romantico', '&genre=46'),
  FilterOption('Samurai', '&genre=26'),
  FilterOption('Scuola', '&genre=27'),
  FilterOption('Seinen', '&genre=29'),
  FilterOption('Sentimentale', '&genre=25'),
  FilterOption('Shoujo', '&genre=30'),
  FilterOption('Shoujo Ai', '&genre=31'),
  FilterOption('Shounen', '&genre=32'),
  FilterOption('Shounen Ai', '&genre=33'),
  FilterOption('Slice of Life', '&genre=34'),
  FilterOption('Soprannaturale', '&genre=37'),
  FilterOption('Spazio', '&genre=35'),
  FilterOption('Sport', '&genre=36'),
  FilterOption('Storico', '&genre=12'),
  FilterOption('Superpoteri', '&genre=38'),
  FilterOption('Thriller', '&genre=39'),
  FilterOption('Vampiri', '&genre=40'),
  FilterOption('Yaoi', '&genre=41'),
  FilterOption('Yuri', '&genre=42'),
];

List<FilterOption> _status() => [
  FilterOption('In corso', '&status=0'),
  FilterOption('Finiti', '&status=1'),
  FilterOption('Annunciati', '&status=2'),
  FilterOption('Droppato', '&status=3'),
];

List<FilterOption> _order() => [
  FilterOption('Standard', '&sort=0', selected: true),
  FilterOption('Ultime aggiunte', '&sort=1'),
  FilterOption('Alfabetico A-Z', '&sort=2'),
  FilterOption('Alfabetico Z-A', '&sort=3'),
  FilterOption('Più vecchi', '&sort=4'),
  FilterOption('Più recenti', '&sort=5'),
  FilterOption('Più visti', '&sort=6'),
];

List<FilterOption> _seasons() => [
  FilterOption('Autunno', '&season=fall'),
  FilterOption('Estate', '&season=summer'),
  FilterOption('Primavera', '&season=spring'),
  FilterOption('Inverno', '&season=winter'),
  FilterOption('Sconosciuta', '&season=unknown'),
];

List<FilterOption> _subtitles() => [
  FilterOption('Subbato', '&dub=0'),
  FilterOption('Doppiato', '&dub=1'),
];

List<FilterOption> _sounds() => [
  FilterOption('Giapponese', '&language=jp'),
  FilterOption('Italiano', '&language=it'),
  FilterOption('Cinese', '&language=ch'),
  FilterOption('Coreano', '&language=kr'),
  FilterOption('Inglese', '&language=en'),
];

List<FilterOption> _types() => [
  FilterOption('Anime', '&type=0'),
  FilterOption('Film', '&type=4'),
  FilterOption('OVA', '&type=1'),
  FilterOption('ONA', '&type=2'),
  FilterOption('Speciale', '&type=3'),
  FilterOption('Music', '&type=5'),
];

List<FilterOption> _studios() => [
  FilterOption('Sconosciuto', '&studio=Sconosciuto'),
  FilterOption('2:10 AM Animation', '&studio=2%3A10+AM+Animation'),
  FilterOption('3xCube', '&studio=3xCube'),
  FilterOption('8bit', '&studio=8bit'),
  FilterOption('A-1 Pictures', '&studio=A-1+Pictures'),
  FilterOption('A-Real', '&studio=A-Real'),
  FilterOption('A.C.G.T.', '&studio=A.C.G.T.'),
  FilterOption('Acca effe', '&studio=Acca+effe'),
  FilterOption('Actas', '&studio=Actas'),
  FilterOption('AIC', '&studio=AIC'),
  FilterOption('AIC A.S.T.A.', '&studio=AIC+A.S.T.A.'),
  FilterOption('AIC Build', '&studio=AIC+Build'),
  FilterOption('AIC Classic', '&studio=AIC+Classic'),
  FilterOption('AIC Plus+', '&studio=AIC+Plus%2B'),
  FilterOption('AIC Spirits', '&studio=AIC+Spirits'),
  FilterOption('Ajia-Do', '&studio=Ajia-Do'),
  FilterOption('Albacrow', '&studio=Albacrow'),
  FilterOption('An DerCen', '&studio=An+DerCen'),
  FilterOption('Anima', '&studio=Anima'),
  FilterOption('Anima&Co.', '&studio=Anima%26Co.'),
  FilterOption('animate Film', '&studio=animate+Film'),
  FilterOption('Animation Do', '&studio=Animation+Do'),
  FilterOption('Anpro', '&studio=Anpro'),
  FilterOption('AQUA ARIS', '&studio=AQUA+ARIS'),
  FilterOption('Ark', '&studio=Ark'),
  FilterOption('Arms', '&studio=Arms'),
  FilterOption('Artland', '&studio=Artland'),
  FilterOption('Arvo Animation', '&studio=Arvo+Animation'),
  FilterOption('Asahi Production', '&studio=Asahi+Production'),
  FilterOption('Asatsu DK', '&studio=Asatsu+DK'),
  FilterOption('Ascension', '&studio=Ascension'),
  FilterOption('Asread', '&studio=Asread'),
  FilterOption('AXsiZ', '&studio=AXsiZ'),
  FilterOption('B.CMAY PICTURES', '&studio=B.CMAY+PICTURES'),
  FilterOption('B&T', '&studio=B%26T'),
  FilterOption('Bakken Record', '&studio=Bakken+Record'),
  FilterOption('Bandai Namco Pictures', '&studio=Bandai+Namco+Pictures'),
  FilterOption('Barnum Studio', '&studio=Barnum+Studio'),
  FilterOption('Bee Media', '&studio=Bee+Media'),
  FilterOption('Bee Train', '&studio=Bee+Train'),
  FilterOption('BeSTACK', '&studio=BeSTACK'),
  FilterOption('Bibury Animation Studios', '&studio=Bibury+Animation+Studios'),
  FilterOption('BigFireBird Animation', '&studio=BigFireBird+Animation'),
  FilterOption('Blade', '&studio=Blade'),
  FilterOption('Bones', '&studio=Bones'),
  FilterOption('Bouncy', '&studio=Bouncy'),
  FilterOption("Brain's Base", '&studio=Brain\'s+Base'),
  FilterOption('Bridge', '&studio=Bridge'),
  FilterOption('Buemon', '&studio=Buemon'),
  FilterOption('C-Station', '&studio=C-Station'),
  FilterOption('C2C', '&studio=C2C'),
  FilterOption('CG Year', '&studio=CG+Year'),
  FilterOption('CGCG Studio', '&studio=CGCG+Studio'),
  FilterOption('Chaos Project', '&studio=Chaos+Project'),
  FilterOption('Chengdu Coco Cartoon', '&studio=Chengdu+Coco+Cartoon'),
  FilterOption(
    "Children's Playground Entertainment",
    '&studio=Children\'s+Playground+Entertainment',
  ),
  FilterOption('CloverWorks', '&studio=CloverWorks'),
  FilterOption(
    'Colored-Pencil Animation Design',
    '&studio=Colored-Pencil+Animation+Design',
  ),
  FilterOption('CoMix Wave Films', '&studio=CoMix+Wave+Films'),
  FilterOption('Connect', '&studio=Connect'),
  FilterOption('Craftar Studios', '&studio=Craftar+Studios'),
  FilterOption('Creators in Pack', '&studio=Creators+in+Pack'),
  FilterOption('CygamesPictures', '&studio=CygamesPictures'),
  FilterOption(
    'DandeLion Animation Studio',
    '&studio=DandeLion+Animation+Studio',
  ),
  FilterOption('Daume', '&studio=Daume'),
  FilterOption('David Production', '&studio=David+Production'),
  FilterOption(
    'Digital Network Animation',
    '&studio=Digital+Network+Animation',
  ),
  FilterOption('Diomedea', '&studio=Diomedea'),
  FilterOption('Djinn Power', '&studio=Djinn+Power'),
  FilterOption('DLE', '&studio=DLE'),
  FilterOption('DMM pictures', '&studio=DMM+pictures'),
  FilterOption('DMM.futureworks', '&studio=DMM.futureworks'),
  FilterOption('Doga Kobo', '&studio=Doga+Kobo'),
  FilterOption('domerica', '&studio=domerica'),
  FilterOption('Dongwoo A&E', '&studio=Dongwoo+A%26E'),
  FilterOption('DR Movie', '&studio=DR+Movie'),
  FilterOption('DRAWIZ', '&studio=DRAWIZ'),
  FilterOption('Drive', '&studio=Drive'),
  FilterOption('drop', '&studio=drop'),
  FilterOption('Dwango', '&studio=Dwango'),
  FilterOption('Dynamo Pictures', '&studio=Dynamo+Pictures'),
  FilterOption('E&G Films', '&studio=E%26G+Films'),
  FilterOption('Egg Firm', '&studio=Egg+Firm'),
  FilterOption('EKACHI EPILKA', '&studio=EKACHI+EPILKA'),
  FilterOption('Emon', '&studio=Emon'),
  FilterOption('EMT Squared', '&studio=EMT+Squared'),
  FilterOption('Encourage Films', '&studio=Encourage+Films'),
  FilterOption('ENGI', '&studio=ENGI'),
  FilterOption('Enishiya', '&studio=Enishiya'),
  FilterOption('Ether Kitten', '&studio=Ether+Kitten'),
  FilterOption('Ezόla', '&studio=Ezόla'),
  FilterOption('Fanworks', '&studio=Fanworks'),
  FilterOption('feel.', '&studio=feel.'),
  FilterOption('Felix Film', '&studio=Felix+Film'),
  FilterOption('Fifth Avenue', '&studio=Fifth+Avenue'),
  FilterOption('Frontier Works', '&studio=Frontier+Works'),
  FilterOption('Fuji TV', '&studio=Fuji+TV'),
  FilterOption('G-angle', '&studio=G-angle'),
  FilterOption('G&G Entertainment', '&studio=G%26G+Entertainment'),
  FilterOption('Gaina', '&studio=Gaina'),
  FilterOption('Gainax', '&studio=Gainax'),
  FilterOption('Gainax Kyoto', '&studio=Gainax+Kyoto'),
  FilterOption('Gallop', '&studio=Gallop'),
  FilterOption('Gathering', '&studio=Gathering'),
  FilterOption('GEEK TOYS', '&studio=GEEK+TOYS'),
  FilterOption('GEMBA', '&studio=GEMBA'),
  FilterOption('Geno Studio', '&studio=Geno+Studio'),
  FilterOption('Giga Production', '&studio=Giga+Production'),
  FilterOption('Ginga Ya', '&studio=Ginga+Ya'),
  FilterOption('GoHands', '&studio=GoHands'),
  FilterOption('Gonzo', '&studio=Gonzo'),
  FilterOption('Gosay Studio', '&studio=Gosay+Studio'),
  FilterOption('Graphinica', '&studio=Graphinica'),
  FilterOption('Green Monster Team', '&studio=Green+Monster+Team'),
  FilterOption('GRIZZLY', '&studio=GRIZZLY'),
  FilterOption('Group TAC', '&studio=Group+TAC'),
  FilterOption('Guton Animation Studio', '&studio=Guton+Animation+Studio'),
  FilterOption('Hal Film Maker', '&studio=Hal+Film+Maker'),
  FilterOption(
    'Haoliners Animation League',
    '&studio=Haoliners+Animation+League',
  ),
  FilterOption('Hoods Drifters Studio', '&studio=Hoods+Drifters+Studio'),
  FilterOption('Hoods Entertainment', '&studio=Hoods+Entertainment'),
  FilterOption('HOTZIPANG', '&studio=HOTZIPANG'),
  FilterOption('ILCA', '&studio=ILCA'),
  FilterOption('Imagica Lab.', '&studio=Imagica+Lab.'),
  FilterOption('Imagin', '&studio=Imagin'),
  FilterOption('Imagineer', '&studio=Imagineer'),
  FilterOption('Irawias', '&studio=Irawias'),
  FilterOption('Issen', '&studio=Issen'),
  FilterOption('ixtl', '&studio=ixtl'),
  FilterOption('J.C.Staff', '&studio=J.C.Staff'),
  FilterOption('Japan Taps', '&studio=Japan+Taps'),
  FilterOption('Japan Vistec', '&studio=Japan+Vistec'),
  FilterOption('Jinnis Animation Studios', '&studio=Jinnis+Animation+Studios'),
  FilterOption('Kachidoki Studio', '&studio=Kachidoki+Studio'),
  FilterOption('Kamikaze Douga', '&studio=Kamikaze+Douga'),
  FilterOption('Karaku', '&studio=Karaku'),
  FilterOption(
    'Kazami Gakuen Koushiki Douga-bu',
    '&studio=Kazami+Gakuen+Koushiki+Douga-bu',
  ),
  FilterOption('Khara', '&studio=Khara'),
  FilterOption('Kinema Citrus', '&studio=Kinema+Citrus'),
  FilterOption('KJJ Animation', '&studio=KJJ+Animation'),
  FilterOption('Kyoto Animation', '&studio=Kyoto+Animation'),
  FilterOption('Kyotoma', '&studio=Kyotoma'),
  FilterOption('LandQ studios', '&studio=LandQ+s'),
  FilterOption('Lapin Track', '&studio=Lapin+Track'),
  FilterOption('Larx Entertainment', '&studio=Larx+Entertainment'),
  FilterOption('Lay-duce', '&studio=Lay-duce'),
  FilterOption('Lerche', '&studio=Lerche'),
  FilterOption('Lesprit', '&studio=Lesprit'),
  FilterOption('LICO', '&studio=LICO'),
  FilterOption('Lide', '&studio=Lide'),
  FilterOption('LIDENFILMS', '&studio=LIDENFILMS'),
  FilterOption('Life Work', '&studio=Life+Work'),
  FilterOption('Lilix', '&studio=Lilix'),
  FilterOption('Lingsanwu Animation', '&studio=Lingsanwu+Animation'),
  FilterOption('Live2D Creative Studio', '&studio=Live2D+Creative+Studio'),
  FilterOption('LMD', '&studio=LMD'),
  FilterOption('M.S.C', '&studio=M.S.C'),
  FilterOption('Madhouse', '&studio=Madhouse'),
  FilterOption('Magia Doraglier', '&studio=Magia+Doraglier'),
  FilterOption('Magic Bus', '&studio=Magic+Bus'),
  FilterOption('Maho Film', '&studio=Maho+Film'),
  FilterOption('Manglobe', '&studio=Manglobe'),
  FilterOption('MAPPA', '&studio=MAPPA'),
  FilterOption('Marvy Jack', '&studio=Marvy+Jack'),
  FilterOption('Marza Animation Planet', '&studio=Marza+Animation+Planet'),
  FilterOption('MASTER LIGHTS', '&studio=MASTER+LIGHTS'),
  FilterOption('Millepensee', '&studio=Millepensee'),
  FilterOption('monofilmo', '&studio=monofilmo'),
  FilterOption('Mushi Production', '&studio=Mushi+Production'),
  FilterOption('Nakamura Production', '&studio=Nakamura+Production'),
  FilterOption('Namu Animation', '&studio=Namu+Animation'),
  FilterOption('NAZ', '&studio=NAZ'),
  FilterOption('Nexus', '&studio=Nexus'),
  FilterOption('Nihon Ad Systems', '&studio=Nihon+Ad+Systems'),
  FilterOption('Nippon Animation', '&studio=Nippon+Animation'),
  FilterOption('Nomad', '&studio=Nomad'),
  FilterOption('Nut', '&studio=Nut'),
  FilterOption('Office DCI', '&studio=Office+DCI'),
  FilterOption('Office Nobu', '&studio=Office+Nobu'),
  FilterOption('Okuruto Noboru', '&studio=Okuruto+Noboru'),
  FilterOption('OLM', '&studio=OLM'),
  FilterOption('Orange', '&studio=Orange'),
  FilterOption('Ordet', '&studio=Ordet'),
  FilterOption('P.A. Works', '&studio=P.A.+Works'),
  FilterOption('P.I.C.S.', '&studio=P.I.C.S.'),
  FilterOption('Palm Studio', '&studio=Palm+Studio'),
  FilterOption('Passione', '&studio=Passione'),
  FilterOption('Pastel', '&studio=Pastel'),
  FilterOption('Pb Animation Co. Ltd.', '&studio=Pb+Animation+Co.+Ltd.'),
  FilterOption('Picture Magic', '&studio=Picture+Magic'),
  FilterOption('Pierrot Plus', '&studio=Pierrot+Plus'),
  FilterOption('Pine Jam', '&studio=Pine+Jam'),
  FilterOption('Planet', '&studio=Planet'),
  FilterOption('Platinum Vision', '&studio=Platinum+Vision'),
  FilterOption('Plum', '&studio=Plum'),
  FilterOption('Polygon Pictures', '&studio=Polygon+Pictures'),
  FilterOption('PRA', '&studio=PRA'),
  FilterOption('Primastea', '&studio=Primastea'),
  FilterOption('PrimeTime', '&studio=PrimeTime'),
  FilterOption('production doA', '&studio=production+doA'),
  FilterOption('Production GoodBook', '&studio=Production+GoodBook'),
  FilterOption('Production I.G', '&studio=Production+I.G'),
  FilterOption('Production IMS', '&studio=Production+IMS'),
  FilterOption('Production Reed', '&studio=Production+Reed'),
  FilterOption('Project No.9', '&studio=Project+No.9'),
  FilterOption('Purple Cow Studio Japan', '&studio=Purple+Cow+Studio+Japan'),
  FilterOption('Qualia Animation', '&studio=Qualia+Animation'),
  FilterOption('Qubic Pictures', '&studio=Qubic+Pictures'),
  FilterOption('Radix', '&studio=Radix'),
  FilterOption('Remic', '&studio=Remic'),
  FilterOption('Revoroot', '&studio=Revoroot'),
  FilterOption('Rising Force', '&studio=Rising+Force'),
  FilterOption('Saetta', '&studio=Saetta'),
  FilterOption('SANZIGEN', '&studio=SANZIGEN'),
  FilterOption('Satelight', '&studio=Satelight'),
  FilterOption('Science SARU', '&studio=Science+SARU'),
  FilterOption('Seven', '&studio=Seven'),
  FilterOption('Seven Arcs', '&studio=Seven+Arcs'),
  FilterOption('Seven Arcs Pictures', '&studio=Seven+Arcs+Pictures'),
  FilterOption(
    'Seven Stone Entertainment',
    '&studio=Seven+Stone+Entertainment',
  ),
  FilterOption('Shaft', '&studio=Shaft'),
  FilterOption(
    'Shanghai Foch Film Culture Investment',
    '&studio=Shanghai+Foch+Film+Culture+Investment',
  ),
  FilterOption('Shin-Ei Animation', '&studio=Shin-Ei+Animation'),
  FilterOption('Shinkuukan', '&studio=Shinkuukan'),
  FilterOption('Shirogumi', '&studio=Shirogumi'),
  FilterOption('Shuka', '&studio=Shuka'),
  FilterOption('Signal.MD', '&studio=Signal.MD'),
  FilterOption('Silver', '&studio=Silver'),
  FilterOption('Silver Link.', '&studio=Silver+Link.'),
  FilterOption('Sola Digital Arts', '&studio=Sola+Digital+Arts'),
  FilterOption('Space Neko Company', '&studio=Space+Neko+Company'),
  FilterOption('Stingray', '&studio=Stingray'),
  FilterOption('Studio 3Hz', '&studio=Studio+3Hz'),
  FilterOption('Studio 4°C', '&studio=Studio+4°C'),
  FilterOption('Studio A-CAT', '&studio=Studio+A-CAT'),
  FilterOption('Studio Animal', '&studio=Studio+Animal'),
  FilterOption('Studio Bind', '&studio=Studio+Bind'),
  FilterOption('Studio Blanc', '&studio=Studio+Blanc'),
  FilterOption('Studio Chizu', '&studio=Studio+Chizu'),
  FilterOption('Studio Colorido', '&studio=Studio+Colorido'),
  FilterOption('Studio Comet', '&studio=Studio+Comet'),
  FilterOption('Studio Deen', '&studio=Studio+Deen'),
  FilterOption('Studio elle', '&studio=Studio+elle'),
  FilterOption('Studio Fantasia', '&studio=Studio+Fantasia'),
  FilterOption('Studio Flad', '&studio=Studio+Flad'),
  FilterOption('Studio Ghibli', '&studio=Studio+Ghibli'),
  FilterOption('Studio Gokumi', '&studio=Studio+Gokumi'),
  FilterOption('Studio Hibari', '&studio=Studio+Hibari'),
  FilterOption('Studio Hokiboshi', '&studio=Studio+Hokiboshi'),
  FilterOption('Studio Kafka', '&studio=Studio+Kafka'),
  FilterOption('Studio Kai', '&studio=Studio+Kai'),
  FilterOption('Studio Kikan', '&studio=Studio+Kikan'),
  FilterOption('Studio LAN', '&studio=Studio+LAN'),
  FilterOption('Studio Lings', '&studio=Studio+Lings'),
  FilterOption('Studio Live', '&studio=Studio+Live'),
  FilterOption('Studio Matrix', '&studio=Studio+Matrix'),
  FilterOption('Studio Mausu', '&studio=Studio+Mausu'),
  FilterOption('Studio Palette', '&studio=Studio+Palette'),
  FilterOption('Studio Pierrot', '&studio=Studio+Pierrot'),
  FilterOption('Studio Ponoc', '&studio=Studio+Ponoc'),
  FilterOption('Studio PuYUKAI', '&studio=Studio+PuYUKAI'),
  FilterOption('Studio Rikka', '&studio=Studio+Rikka'),
  FilterOption('Studio Signpost', '&studio=Studio+Signpost'),
  FilterOption('Studio VOLN', '&studio=Studio+VOLN'),
  FilterOption('Studio! Cucuri', '&studio=Studio!+Cucuri'),
  FilterOption('Sublimation', '&studio=Sublimation'),
  FilterOption('Success Corp.', '&studio=Success+Corp.'),
  FilterOption('Suiseisha', '&studio=Suiseisha'),
  FilterOption('Sunrise', '&studio=Sunrise'),
  FilterOption('Sunrise Beyond', '&studio=Sunrise+Beyond'),
  FilterOption('Super Normal Studio', '&studio=Super+Normal+Studio'),
  FilterOption('SynergySP', '&studio=SynergySP'),
  FilterOption('Tama Production', '&studio=Tama+Production'),
  FilterOption('Tatsunoko Production', '&studio=Tatsunoko+Production'),
  FilterOption('Team TillDawn', '&studio=Team+TillDawn'),
  FilterOption('teamKG', '&studio=teamKG'),
  FilterOption('Tear Studio', '&studio=Tear+Studio'),
  FilterOption('Telecom Animation Film', '&studio=Telecom+Animation+Film'),
  FilterOption(
    'Tencent Animation & Comics',
    '&studio=Tencent+Animation+%26+Comics',
  ),
  FilterOption('Tencent Penguin Pictures', '&studio=Tencent+Penguin+Pictures'),
  FilterOption('Tezuka Productions', '&studio=Tezuka+Productions'),
  FilterOption('The Answer Studio', '&studio=The+Answer+Studio'),
  FilterOption('Think Corporation', '&studio=Think+Corporation'),
  FilterOption('Thundray', '&studio=Thundray'),
  FilterOption('TMS Entertainment', '&studio=TMS+Entertainment'),
  FilterOption('TNK', '&studio=TNK'),
  FilterOption('Toei Animation', '&studio=Toei+Animation'),
  FilterOption(
    'Toho Interactive Animation',
    '&studio=Toho+Interactive+Animation',
  ),
  FilterOption('Tokyo Kids', '&studio=Tokyo+Kids'),
  FilterOption('Tokyo Movie Shinsha', '&studio=Tokyo+Movie+Shinsha'),
  FilterOption('Tomason', '&studio=Tomason'),
  FilterOption('Topcraft', '&studio=Topcraft'),
  FilterOption('Trans Arts', '&studio=Trans+Arts'),
  FilterOption('Triangle Staff', '&studio=Triangle+Staff'),
  FilterOption('TriF Studio', '&studio=TriF+Studio'),
  FilterOption('Trigger', '&studio=Trigger'),
  FilterOption('Trinet Entertainment', '&studio=Trinet+Entertainment'),
  FilterOption('TROYCA', '&studio=TROYCA'),
  FilterOption('Twilight Studio', '&studio=Twilight+Studio'),
  FilterOption('Twin Engine', '&studio=Twin+Engine'),
  FilterOption('TYO Animations', '&studio=TYO+Animations'),
  FilterOption('Typhoon Graphics', '&studio=Typhoon+Graphics'),
  FilterOption('ufotable', '&studio=ufotable'),
  FilterOption('Urban Product', '&studio=Urban+Product'),
  FilterOption('UWAN Pictures', '&studio=UWAN+Pictures'),
  FilterOption('Vega Entertainment', '&studio=Vega+Entertainment'),
  FilterOption('Venet', '&studio=Venet'),
  FilterOption('Visual Flight', '&studio=Visual+Flight'),
  FilterOption('W-Toon Studio', '&studio=W-Toon+Studio'),
  FilterOption('WAO World', '&studio=WAO+World'),
  FilterOption('Wawayu Animation', '&studio=Wawayu+Animation'),
  FilterOption('White Fox', '&studio=White+Fox'),
  FilterOption('Wit Studio', '&studio=Wit+Studio'),
  FilterOption('Wolfsbane', '&studio=Wolfsbane'),
  FilterOption('Xebec', '&studio=Xebec'),
  FilterOption('XFLAG', '&studio=XFLAG'),
  FilterOption(
    'Xiaoying Feiyang Pictures',
    '&studio=Xiaoying+Feiyang+Pictures',
  ),
  FilterOption('Yaoyorozu', '&studio=Yaoyorozu'),
  FilterOption('Yokohama Animation Lab', '&studio=Yokohama+Animation+Lab'),
  FilterOption('Yostar Pictures', '&studio=Yostar+Pictures'),
  FilterOption('Yumeta Company', '&studio=Yumeta+Company'),
  FilterOption('Zero-G', '&studio=Zero-G'),
  FilterOption('Zero-G Room', '&studio=Zero-G+Room'),
  FilterOption('Zexcs', '&studio=Zexcs'),
];
