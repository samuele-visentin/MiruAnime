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
    test('build an APK for each architecture', () {
      final options = BuildOptions.parse(['android']);
      expect(androidBuildArguments(options, '2.0.0', universal: false), [
        'build',
        'apk',
        '--release',
        '--obfuscate',
        '--split-debug-info=symbols/2.0.0',
        '--split-per-abi',
        '--android-project-arg=force-version-code-ignoring-abi=true',
      ]);
    });

    test('build the universal APK', () {
      final options = BuildOptions.parse(['android']);
      expect(androidBuildArguments(options, '2.0.0', universal: true), [
        'build',
        'apk',
        '--release',
        '--obfuscate',
        '--split-debug-info=symbols/2.0.0',
      ]);
    });

    test('leave the signature out of every APK if asked', () {
      final options = BuildOptions.parse(['android', '--unsigned']);
      for (final universal in [false, true]) {
        expect(
          androidBuildArguments(options, '2.0.0', universal: universal),
          contains('--android-project-arg=unsigned=true'),
        );
      }
    });
  });

  test('the iOS app is obfuscated and has no signature', () {
    expect(iosBuildArguments('2.0.0'), [
      'build',
      'ios',
      '--release',
      '--no-codesign',
      '--obfuscate',
      '--split-debug-info=symbols/2.0.0',
    ]);
  });

  test('the sites without a client ID are found', () {
    expect(sitesWithoutClientId({'A': '1', 'B': '', 'C': ' '}), ['B', 'C']);
    expect(sitesWithoutClientId({'A': '1'}), isEmpty);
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
