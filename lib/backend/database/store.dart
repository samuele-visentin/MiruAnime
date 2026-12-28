import 'package:miru_anime/objectbox.g.dart';

class ObjectBox {
  static late Store store;

  static Future<void> init() async {
    store = await openStore();
  }
}
