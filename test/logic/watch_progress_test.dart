import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_details.dart';

void main() {
  const duration = Duration(minutes: 24);
  const half = Duration(minutes: 12);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('an anime never opened starts from the first episode', () async {
    final details = await openDetails();

    expect(details.nextToWatch!.title, '1');
    expect(details.isResuming, isFalse);
  });

  test('an episode left halfway is resumed from there', () async {
    final details = await openDetails();
    var updates = 0;
    details.addListener(() => updates++);
    final episode = details.episodes.first;
    details.markWatched(episode);
    details.saveProgress(episode, half, duration);

    expect(updates, 2);
    expect(details.nextToWatch, episode);
    expect(details.isResuming, isTrue);
    expect(details.positionOf(episode), half);
    expect(details.positionOf(details.episodes.last), Duration.zero);

    // Opening it again doesn't lose the position.
    details.markWatched(episode);
    expect(details.positionOf(episode), half);
  });

  test('after a finished episode comes the following one', () async {
    final details = await openDetails();
    final episode = details.episodes.first;
    details.saveProgress(episode, const Duration(minutes: 23), duration);

    expect(details.nextToWatch, details.episodes[1]);
    expect(details.isResuming, isFalse);
    expect(details.positionOf(episode), Duration.zero);
  });

  test('after the last episode there is nothing else', () async {
    final details = await openDetails();
    details.saveProgress(details.episodes.last, duration, duration);

    expect(details.nextToWatch, details.episodes.last);
    expect(details.isResuming, isFalse);
  });

  test('the progress is there also when the page is opened again', () async {
    final first = await openDetails();
    first.saveProgress(first.episodes[1], half, duration);
    await Future<void>.delayed(Duration.zero);
    final second = await openDetails();

    expect(second.nextToWatch!.title, first.episodes[1].title);
    expect(second.isResuming, isTrue);
    expect(second.positionOf(second.episodes[1]), half);
  });
}
