import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/widgets/title_close_button.dart';
import 'package:photo_view/photo_view.dart';
import 'package:url_launcher/url_launcher.dart';

class ViewImage extends StatelessWidget {
  final String url;
  final bool useCache;
  final String title;
  const ViewImage({super.key, required this.url, this.useCache = true, this.title = 'Fullscreen Image'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TitleWithCloseButton(text: title),
            Expanded(
              child: GestureDetector(
                onLongPress: () async {
                  await launchUrl(Uri.parse(url));
                },
                child: PhotoView(
                  filterQuality: FilterQuality.high,
                  backgroundDecoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface
                  ),
                  imageProvider: (useCache ? CachedNetworkImageProvider(url) : NetworkImage(url)) as ImageProvider<Object>,
                  maxScale: PhotoViewComputedScale.covered * 2,
                  minScale: PhotoViewComputedScale.contained * 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


