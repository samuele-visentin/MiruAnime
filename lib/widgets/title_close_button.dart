import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class TitleWithCloseButton extends StatelessWidget {
  final String text;
  const TitleWithCloseButton({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 25,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: FaIcon(
                    FontAwesomeIcons.chevronLeft,
                    size: 20,
                    color: Theme.of(context).colorScheme.secondary
                  ),
                ),
              ),
            ),
            SizedBox(
              width: MediaQuery.of(context).size.width * 0.7,
              child: Text(text, style: Theme.of(context).textTheme.bodyLarge, textAlign: TextAlign.center,)
            ),
          ],
        ),
      ),
    );
  }
}
