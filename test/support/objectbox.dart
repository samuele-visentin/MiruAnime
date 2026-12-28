import 'dart:ffi';

import 'package:miru_anime/objectbox.g.dart';

/// The reason to skip the tests that need the database, or null if its library
/// is installed. To install it, run
/// `bash <(curl -s https://raw.githubusercontent.com/objectbox/objectbox-dart/main/install.sh)`.
final String? objectBoxMissing = _check();

String? _check() {
  for (final name in [
    'libobjectbox.so',
    'lib/libobjectbox.so',
    'libobjectbox.dylib',
    'lib/libobjectbox.dylib',
    'objectbox.dll',
    'lib/objectbox.dll',
  ]) {
    try {
      DynamicLibrary.open(name);
      return null;
    } on ArgumentError {
      // Not here.
    }
  }
  return 'The ObjectBox library is not installed';
}

var _stores = 0;

/// Opens an empty database in memory.
Store openTestStore() =>
    Store(getObjectBoxModel(), directory: 'memory:test-${_stores++}');
