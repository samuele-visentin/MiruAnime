// Builds the release packages of the app, on any computer that has Flutter:
//
//   dart run tool/build.dart android
//   dart run tool/build.dart ios
//
// Run it with --help to see all the options.

import 'dart:io';

// The script starts before "pub get", when the packages can't be found.
// ignore: avoid_relative_lib_imports
import '../lib/backend/sites/account/client_ids.dart';
import 'src/build_options.dart';

const _outputDir = 'dist';
const _apkDir = 'build/app/outputs/flutter-apk';
const _iosAppDir = 'build/ios/iphoneos';

Future<void> main(List<String> arguments) async {
  // The paths below are relative to the root of the project.
  Directory.current = File.fromUri(Platform.script).parent.parent;

  try {
    final options = BuildOptions.parse(arguments);
    if (options.showHelp) {
      stdout.writeln(BuildOptions.usage);
      return;
    }
    await _build(options);
  } on BuildException catch (error) {
    stderr.writeln('\n${error.message}');
    exitCode = 1;
  }
}

Future<void> _build(BuildOptions options) async {
  final targets = options.targetsFor(isMacOS: Platform.isMacOS);
  final version = readVersion(File('pubspec.yaml').readAsStringSync());

  await _run('flutter', ['pub', 'get']);
  if (options.runTests) {
    await _run('flutter', ['analyze']);
    await _run('flutter', ['test']);
  }

  Directory(_outputDir).createSync();
  final packages = [
    for (final target in targets)
      ...switch (target) {
        BuildTarget.android => await _buildAndroid(options, version),
        BuildTarget.ios => await _buildIos(version),
      },
  ];

  _warnAboutClientIds();
  stdout.writeln('\nPackages:');
  for (final package in packages) {
    final megabytes = package.lengthSync() / (1024 * 1024);
    stdout.writeln('  ${package.path} (${megabytes.toStringAsFixed(1)} MB)');
  }
  stdout.writeln(
    '\nDebug symbols, to keep to read the errors of this version:\n'
    '  ${symbolsDir(version)}',
  );
}

void _warnAboutClientIds() {
  final sites = sitesWithoutClientId({
    'AniList': ClientIds.anilist,
    'MyAnimeList': ClientIds.myAnimeList,
  });
  if (sites.isEmpty) return;
  stdout.writeln(
    '\nWARNING: there is no client ID for ${sites.join(' and ')}, so the app '
    "can't log in there. Write it in lib/backend/sites/account/client_ids.dart.",
  );
}

Future<List<File>> _buildAndroid(BuildOptions options, String version) async {
  // Packages of an earlier build must not be taken for new ones.
  final apkDir = Directory(_apkDir);
  if (apkDir.existsSync()) apkDir.deleteSync(recursive: true);

  final packages = <File>[];
  for (final universal in [false, true]) {
    await _run(
      'flutter',
      androidBuildArguments(options, version, universal: universal),
    );
    for (final abi in universal ? ['universal'] : androidAbis) {
      final apk = universal ? 'app-release.apk' : 'app-$abi-release.apk';
      final name = androidPackageName(version, abi, unsigned: options.unsigned);
      packages.add(File('$_apkDir/$apk').copySync('$_outputDir/$name'));
    }
  }
  return packages;
}

Future<List<File>> _buildIos(String version) async {
  await _run('flutter', iosBuildArguments(version));

  // An .ipa is a zip file with the app in a folder named Payload.
  final payload = Directory('$_iosAppDir/Payload');
  if (payload.existsSync()) payload.deleteSync(recursive: true);
  payload.createSync();
  // ditto keeps the symbolic links and the permissions of the app.
  await _run('ditto', ['$_iosAppDir/Runner.app', '${payload.path}/Runner.app']);

  final package = File('$_outputDir/${iosPackageName(version)}');
  if (package.existsSync()) package.deleteSync();
  await _run('ditto', [
    '-c',
    '-k',
    // Without these, a __MACOSX folder could end up next to Payload.
    '--norsrc',
    '--noextattr',
    '--keepParent',
    payload.path,
    package.path,
  ]);
  payload.deleteSync(recursive: true);
  return [package];
}

Future<void> _run(String command, List<String> arguments) async {
  stdout.writeln('\n> $command ${arguments.join(' ')}');
  final Process process;
  try {
    process = await Process.start(
      command,
      arguments,
      mode: ProcessStartMode.inheritStdio,
      // On Windows, flutter is a .bat file.
      runInShell: Platform.isWindows,
    );
  } on ProcessException {
    throw BuildException(
      '$command was not found: check that it is in the PATH.',
    );
  }
  final code = await process.exitCode;
  if (code != 0) {
    throw BuildException('"$command ${arguments.first}" failed ($code).');
  }
}
