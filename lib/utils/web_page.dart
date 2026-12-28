import 'package:flutter/services.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:oauth2_client/interfaces.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the page at [url] over the app: with the browser of the system on phones
/// and tablets, with a page for the remote control on televisions, that often
/// don't have a browser.
///
/// With [inBrowser], phones and tablets leave the app and open the browser. Returns
/// false if the page can't be opened.
Future<bool> openWebPage(String url, {bool inBrowser = false}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    return false;
  }
  try {
    if (Device.isTv) {
      await Device.openWebPage(url);
      return true;
    }
    return await launchUrl(
      uri,
      mode: inBrowser
          ? LaunchMode.externalApplication
          : LaunchMode.inAppBrowserView,
    );
  } on PlatformException {
    return false;
  }
}

/// Shows the login pages on televisions.
class TvWebAuth implements BaseWebAuth {
  const TvWebAuth();

  @override
  Future<String> authenticate({
    required String callbackUrlScheme,
    required String url,
    required String redirectUrl,
    Map<String, dynamic>? opts,
  }) async {
    final result = await Device.openWebPage(
      url,
      callbackScheme: callbackUrlScheme,
    );
    if (result == null) {
      throw PlatformException(code: 'CANCELED', message: 'The page was closed');
    }
    return result;
  }
}
