import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';

class AppUpdater {
  static const releasesUrl =
      'https://github.com/samuele-visentin/MiruAnime/releases';
  static const _latestReleaseUrl =
      'https://api.github.com/repos/samuele-visentin/MiruAnime/releases/latest';

  /// The one of this app. It has to be the same as in pubspec.yaml.
  static const version = 'v2.0.2';

  final Dio _dio;

  AppUpdater({Dio? dio}) : _dio = dio ?? sharedDio;

  /// Whether GitHub has a newer release. It is false if GitHub can't be reached.
  Future<bool> checkNewVersions() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(_latestReleaseUrl);
      final latest = response.data?['tag_name'];
      return latest is String && isNewerVersion(latest, than: version);
    } on DioException {
      return false;
    }
  }
}

/// Compares versions like `v1.10` and `1.9.2`.
bool isNewerVersion(String version, {required String than}) {
  final a = _numbers(version);
  final b = _numbers(than);
  for (var i = 0; i < a.length || i < b.length; i++) {
    final difference =
        (a.elementAtOrNull(i) ?? 0) - (b.elementAtOrNull(i) ?? 0);
    if (difference != 0) return difference > 0;
  }
  return false;
}

List<int> _numbers(String version) =>
    RegExp(r'\d+')
        .allMatches(version)
        .map((match) => int.parse(match[0]!))
        .toList();
