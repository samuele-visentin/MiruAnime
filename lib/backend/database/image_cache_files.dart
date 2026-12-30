import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';

/// The images that are kept on the device, to not download them again.
class ImageCacheFiles {
  final Future<Directory> Function() _temporary;
  const ImageCacheFiles([this._temporary = getTemporaryDirectory]);

  Future<List<File>> _files() async {
    final path = '${(await _temporary()).path}/${DefaultCacheManager.key}';
    final directory = Directory(path);
    if (!await directory.exists()) return const [];
    return directory
        .list(recursive: true, followLinks: false)
        .where((entity) => entity is File)
        .cast<File>()
        .toList();
  }

  /// How many bytes they take.
  Future<int> size() async {
    var bytes = 0;
    for (final file in await _files()) {
      try {
        bytes += await file.length();
      } on FileSystemException {
        // It has been removed in the meantime.
      }
    }
    return bytes;
  }

  /// Removes also those that the cache has lost track of.
  Future<void> clear() async {
    for (final file in await _files()) {
      try {
        await file.delete();
      } on FileSystemException {
        // It is in use, or it is already gone.
      }
    }
  }
}
