import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/build_options.dart';

void main() {
  group('targets', () {
    test('are the ones asked for', () {
      final options = BuildOptions.parse(['android', 'ios']);
      expect(options.targetsFor(isMacOS: true), {
        BuildTarget.android,
        BuildTarget.ios,
      });
    });

    test('are all that the computer can build, by default', () {
      final options = BuildOptions.parse([]);
      expect(options.targetsFor(isMacOS: false), {BuildTarget.android});
      expect(options.targetsFor(isMacOS: true), BuildTarget.values.toSet());
    });

    test('include iOS only on a Mac', () {
      for (final target in ['ios', 'all']) {
        expect(
          () => BuildOptions.parse([target]).targetsFor(isMacOS: false),
          throwsA(isA<BuildException>()),
        );
      }
    });

    test('must be known', () {
      expect(
        () => BuildOptions.parse(['windows']),
        throwsA(
          isA<BuildException>().having(
            (error) => error.message,
            'message',
            contains('"windows"'),
          ),
        ),
      );
    });
  });

  group('Android arguments', () {
    test('build a signed APK for each architecture, by default', () {
      expect(androidBuildArguments(BuildOptions.parse(['android'])), [
        'build',
        'apk',
        '--release',
        '--split-per-abi',
      ]);
    });

    test('follow the options', () {
      final options = BuildOptions.parse([
        'android',
        '--universal',
        '--unsigned',
      ]);
      expect(androidBuildArguments(options), [
        'build',
        'apk',
        '--release',
        '--android-project-arg=unsigned=true',
      ]);
    });
  });

  test('the client IDs that are missing are found', () {
    expect(missingClientIds('ANILIST_ID=1\r\nMAL_ID=a=b\r\n'), isEmpty);
    expect(missingClientIds('ANILIST_ID=ID\nMAL_ID=\n'), [
      'ANILIST_ID',
      'MAL_ID',
    ]);
    expect(missingClientIds(''), ['ANILIST_ID', 'MAL_ID']);
  });

  test('a client secret in the .env file stops the build', () {
    expect(
      () => missingClientIds('ANILIST_ID=1\nANILIST_SECRET=x\nMAL_ID=2'),
      throwsA(
        isA<BuildException>().having(
          (error) => error.message,
          'message',
          allOf(contains('ANILIST_SECRET'), isNot(contains('x,'))),
        ),
      ),
    );
    expect(missingClientIds('# SECRET=x\nANILIST_ID=1\nMAL_ID=2'), isEmpty);
  });

  test('the version is read without the build number', () {
    expect(readVersion('name: app\nversion: 1.6.0+12\n'), '1.6.0');
    expect(readVersion('version: 2.0.0-beta.1 # comment'), '2.0.0-beta.1');
    expect(() => readVersion('name: app'), throwsA(isA<BuildException>()));
  });

  test('the names of the packages say if they are unsigned', () {
    expect(
      androidPackageName('1.6.0', 'arm64-v8a', unsigned: true),
      'miruanime-1.6.0-arm64-v8a-unsigned.apk',
    );
    expect(
      androidPackageName('1.6.0', 'universal', unsigned: false),
      'miruanime-1.6.0-universal.apk',
    );
    expect(iosPackageName('1.6.0'), 'miruanime-1.6.0-ios-unsigned.ipa');
  });
}
