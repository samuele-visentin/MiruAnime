import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/image_cache_files.dart';

void main() {
  late Directory temporary;
  late ImageCacheFiles images;

  setUp(() {
    temporary = Directory.systemTemp.createTempSync('miru');
    images = ImageCacheFiles(() async => temporary);
  });
  tearDown(() => temporary.deleteSync(recursive: true));

  test('without images there is nothing', () async {
    expect(await images.size(), 0);
    await images.clear();
  });

  test('counts and removes only the images', () async {
    final other = File('${temporary.path}/other')..writeAsBytesSync([1, 2, 3]);
    final folder = Directory('${temporary.path}/${DefaultCacheManager.key}')
      ..createSync();
    File('${folder.path}/a.jpg').writeAsBytesSync(List.filled(1000, 0));
    File('${folder.path}/b.jpg').writeAsBytesSync(List.filled(500, 0));
    expect(await images.size(), 1500);

    await images.clear();
    expect(await images.size(), 0);
    expect(other.existsSync(), isTrue);
  });
}
