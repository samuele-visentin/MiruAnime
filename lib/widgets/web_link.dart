import 'package:fluttertoast/fluttertoast.dart';
import 'package:miru_anime/utils/web_page.dart';

/// Opens the page at [url], or tells the user that it can't be opened.
Future<void> openWebLink(String url, {bool inBrowser = false}) async {
  if (await openWebPage(url, inBrowser: inBrowser)) return;
  Fluttertoast.showToast(msg: 'Non è stato possibile aprire la pagina');
}
