/// Extracts the id from a link to an anime on AniList or MyAnimeList, e.g.
/// `https://anilist.co/anime/21/ONE-PIECE` -> `21`.
int? mediaIdFromLink(String? link) =>
    Uri.tryParse(link ?? '')?.pathSegments
        .map(int.tryParse)
        .nonNulls
        .firstOrNull;
