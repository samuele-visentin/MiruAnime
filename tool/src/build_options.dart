/// An error that the user of the script can fix.
class BuildException implements Exception {
  const BuildException(this.message);

  final String message;

  @override
  String toString() => message;
}

enum BuildTarget { android, ios }

/// The names that Flutter gives to the architectures of the split APKs.
const androidAbis = ['arm64-v8a', 'armeabi-v7a', 'x86_64'];

class BuildOptions {
  const BuildOptions({
    this.targets = const {},
    this.universal = false,
    this.unsigned = false,
    this.runTests = false,
    this.showHelp = false,
  });

  factory BuildOptions.parse(List<String> arguments) {
    final targets = <BuildTarget>{};
    final flags = <String>{};
    for (final argument in arguments) {
      switch (argument) {
        case 'android':
          targets.add(BuildTarget.android);
        case 'ios':
          targets.add(BuildTarget.ios);
        case 'all':
          targets.addAll(BuildTarget.values);
        case '--universal' || '--unsigned' || '--test' || '--help' || '-h':
          flags.add(argument);
        default:
          throw BuildException('Unknown argument "$argument".\n\n$usage');
      }
    }
    return BuildOptions(
      targets: targets,
      universal: flags.contains('--universal'),
      unsigned: flags.contains('--unsigned'),
      runTests: flags.contains('--test'),
      showHelp: flags.contains('--help') || flags.contains('-h'),
    );
  }

  static const usage = '''
Builds the release packages of the app and puts them in the dist folder.

Usage: dart run tool/build.dart [android] [ios] [all] [options]

Without a target, it builds all that this computer can build.

  --universal   One APK for every device, in place of one for each architecture.
  --unsigned    Build APKs without a signature, which can't be installed. By default,
                they have the debug key of the project.
  --test        Run the analyzer and the tests before the build.
  -h, --help    Show this text.

The iOS package needs a Mac with Xcode, and it is never signed.''';

  final Set<BuildTarget> targets;
  final bool universal;
  final bool unsigned;
  final bool runTests;
  final bool showHelp;

  /// The packages to build on this computer.
  Set<BuildTarget> targetsFor({required bool isMacOS}) {
    if (targets.isEmpty) {
      return {BuildTarget.android, if (isMacOS) BuildTarget.ios};
    }
    if (targets.contains(BuildTarget.ios) && !isMacOS) {
      throw const BuildException(
        'The iOS package can only be built on a Mac with Xcode. On another '
        'computer, use the "Build" workflow on GitHub.',
      );
    }
    return targets;
  }
}

List<String> androidBuildArguments(BuildOptions options) => [
  'build',
  'apk',
  '--release',
  if (!options.universal) '--split-per-abi',
  if (options.unsigned) '--android-project-arg=unsigned=true',
];

/// The client IDs that [env], the content of the `.env` file, doesn't have.
///
/// The file ends up inside the packages, where anyone can read it: a client secret
/// in it stops the build.
List<String> missingClientIds(String env) {
  final values = {
    for (final line in env.split('\n'))
      if (line.split('=') case [final key, final value, ...])
        key.trim(): value.trim(),
  };
  final secrets = values.keys.where(
    (key) => !key.startsWith('#') && key.toUpperCase().contains('SECRET'),
  );
  if (secrets.isNotEmpty) {
    throw BuildException(
      'Remove ${secrets.join(', ')} from .env: the app only needs the client IDs, '
      'and the secret would be readable in the packages.',
    );
  }
  return [
    for (final key in ['ANILIST_ID', 'MAL_ID'])
      if (const {null, '', 'ID'}.contains(values[key])) key,
  ];
}

/// Reads the version from `pubspec.yaml`, without the build number.
String readVersion(String pubspec) {
  final version = RegExp(
    r'^version:\s*([^\s+#]+)',
    multiLine: true,
  ).firstMatch(pubspec)?.group(1);
  if (version == null) {
    throw const BuildException('pubspec.yaml has no version.');
  }
  return version;
}

String androidPackageName(
  String version,
  String abi, {
  required bool unsigned,
}) => 'miruanime-$version-$abi${unsigned ? '-unsigned' : ''}.apk';

String iosPackageName(String version) => 'miruanime-$version-ios-unsigned.ipa';
