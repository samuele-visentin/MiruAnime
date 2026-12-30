import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/objectbox.g.dart';

/// Lets a page be built without the library of ObjectBox, if nothing is read or saved.
class NoStore extends Fake implements Store {
  @override
  Box<T> box<T>() => _NoBox<T>();
}

class _NoBox<T> extends Fake implements Box<T> {}
