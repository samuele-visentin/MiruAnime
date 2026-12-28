import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/globals/video_url.dart';

class VupParser {
  final _dio = sharedDio;

  Future<DirectUrlVideo> getUrlVideo(String grabber) async {
    final page =
        (await _dio.get(
              grabber,
              options: Options(
                headers: {
                  'Referer': 'https://www.animeworld.tv/',
                  'User-Agent': userAgent,
                },
              ),
            )).data
            as String;
    final regex = RegExp(r'\[{src: "(.*)",');
    final vupUrl = matchOrThrow(regex, page, 'VUP').group(1);
    return DirectUrlVideo(vupUrl!, {});
  }
}
