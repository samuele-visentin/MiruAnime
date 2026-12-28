import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:photo_view/photo_view.dart';
import 'package:url_launcher/url_launcher.dart';

class ViewImage extends StatelessWidget {
  final String url;
  final String title;
  const ViewImage({super.key, required this.url, this.title = 'Immagine'});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PageLayout(
      title: title,
      showsBack: true,
      builder: (context) => GestureDetector(
        onLongPress: () => launchUrl(Uri.parse(url)),
        child: PhotoView(
          filterQuality: FilterQuality.high,
          backgroundDecoration: BoxDecoration(color: context.colors.surface),
          imageProvider: CachedNetworkImageProvider(url),
          maxScale: PhotoViewComputedScale.covered * 2,
          minScale: PhotoViewComputedScale.contained * 0.5,
        ),
      ),
    ),
  );
}
