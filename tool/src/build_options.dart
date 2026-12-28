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
        case '--unsigned' || '--test' || '--help' || '-h':
          flags.add(argument);
        default:
          throw BuildException('Unknown argument "$argument".\n\n$usage');
      }
    }
    return BuildOptions(
      targets: targets,
      unsigned: flags.contains('--unsigned'),
      runTests: flags.contains('--test'),
      showHelp: flags.contains('--help') || flags.contains('-h'),
    );
  }

  static const usage = '''
Builds the release packages of the app and puts them in the dist folder.

Usage: dart run tool/build.dart [android] [ios] [all] [options]

Without a target, it builds all that this computer can build.

  --unsigned    Build APKs without a signature, which can't be installed. By default,
                they have the debug key of this computer.
  --test        Run the analyzer and the tests before the build.
  -h, --help    Show this text.

Android gets an APK for each architecture and a universal one, for every device.
The iOS package (.ipa) needs a Mac with Xcode, and it is never signed.

The code is obfuscated. To read the errors of a released version, keep its folder in
symbols.''';

  final Set<BuildTarget> targets;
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

/// The arguments that make the Dart code smaller and harder to read. The names taken
/// out are saved in the folder of the [version], to read the errors of the app.
List<String> obfuscationArguments(String version) => [
  '--obfuscate',
  '--split-debug-info=${symbolsDir(version)}',
];

String symbolsDir(String version) => 'symbols/$version';

/// The arguments that build the iOS app.
List<String> iosBuildArguments(String version) => [
  'build',
  'ios',
  '--release',
  '--no-codesign',
  ...obfuscationArguments(version),
];

/// The arguments that build an APK for each architecture, or the [universal] one.
List<String> androidBuildArguments(
  BuildOptions options,
  String version, {
  required bool universal,
}) => [
  'build',
  'apk',
  '--release',
  ...obfuscationArguments(version),
  if (!universal) ...[
    '--split-per-abi',
    // Flutter adds a number for the architecture to the version code. With the same code
    // in every APK, the universal one can replace the others, and the other way round.
    '--android-project-arg=force-version-code-ignoring-abi=true',
  ],
  if (options.unsigned) '--android-project-arg=unsigned=true',
];

/// The sites that have an empty ID in [clientIds].
List<String> sitesWithoutClientId(Map<String, String> clientIds) => [
  for (final MapEntry(key: site, value: id) in clientIds.entries)
    if (id.trim().isEmpty) site,
];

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
