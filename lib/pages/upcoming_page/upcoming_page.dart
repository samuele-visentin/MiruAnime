import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/upcoming_page/specific_upcoming_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/future_content.dart';
import 'package:miru_anime/widgets/skeleton.dart';

/// The seasons whose anime have already been announced.
class UpcomingPage extends StatelessWidget {
  const UpcomingPage({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Prossime uscite',
    builder: (context) => FutureContent(
      load: () => AnimeWorldScraper().getUpcomingSections(),
      loading: const ListSkeleton(itemHeight: AppButton.height),
      builder: (sections) => Builder(
        builder: (context) => ListView.separated(
          padding: context.pagePadding,
          itemCount: sections.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final section = sections[index];
            return AppButton(
              label: section.name,
              icon: Icons.calendar_month_rounded,
              alignStart: true,
              autofocus: index == 0 && FormFactor.of(context).isTv,
              onTap: () => openPage(
                context,
                SpecificUpcomingPage(name: section.name, url: section.url),
              ),
            );
          },
        ),
      ),
    ),
  );
}
