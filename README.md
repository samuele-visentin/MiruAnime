# MiruAnime

MiruAnime is an app made with Flutter to watch anime with Italian subtitles or dubbing. It has a single
interface, that adapts to the screen:

| Device | Version |
|---|---|
| iPhone and iPad | iOS 15.6 or above |
| Android phones and tablets | Android 7.0 or above |
| Android TV | Android 7.0 or above, with the remote control |

## Screenshots

| Home | Anime | Details |
|:---:|:---:|:---:|
| ![Home](images/home.jpg) | ![Page of an anime](images/anime.jpg) | ![Details of an anime](images/details.jpg) |
| **Search** | **Settings** | **Black theme** |
| ![Search](images/explore.jpg) | ![Settings](images/settings.jpg) | ![Home with the black theme](images/home_black.jpg) |

On a tablet:

<img src="images/tablet.jpg" alt="Page of an anime on a tablet" width="700">

On a television:

<img src="images/tv.jpg" alt="Page of an anime on a television" width="700">

## Features

- **Catalogue** of AnimeWorld (an Italian website): rankings, latest episodes, upcoming anime, news, and
  search by title, genre and many other filters.
- **Video player** that starts from the best quality, lets you choose another one, and resumes an episode
  from where you left it. You can also open the videos with another app.
- **Your list**, on the device: the anime you are watching or have finished, with the last episode.
- **AniList and MyAnimeList**: log in to see the anime of your lists too, start from the last episode you
  watched, and update your progress while you watch.
- **Titles and images of the episodes**, with the titles in Italian when there is a translation, otherwise
  in English. When they aren't available, you see the number of the episode.
- **Long anime** divided in groups of episodes, to find the right one quickly.
- **Plot, characters, comments** and similar anime.
- **Two themes**, purple and black for AMOLED screens.

The titles and the images of the episodes come from two free and unofficial services, that don't need an
account: [ani.zip](https://api.ani.zip/mappings?mal_id=52991), which joins the data of AniDB and TheTVDB, and
[Tenrai](https://api.tenrai.org/documentation), which reads the public pages of MyAnimeList. The app sends
them only the ID of the anime.

The list of the app is only on the device. To keep your progress safe, also log in to AniList or
MyAnimeList.

## Development

The app needs Flutter 3.50 or above.

```sh
flutter pub get
flutter test
```

The client IDs of AniList and MyAnimeList are in `lib/backend/sites/account/client_ids.dart`. They aren't
secret. To use your own, create a client on each site, with `miruanime://oauth` as the redirect URL:

- **AniList**: [developer settings](https://anilist.co/settings/developer).
- **MyAnimeList**: [API settings](https://myanimelist.net/apiconfig), with *other* as the app type. The
  *web* type doesn't work, because it needs a client secret.

Never write a client secret in the code: the app doesn't need it, and anyone could read it.

The tests that use the database are skipped if the
[ObjectBox library](https://docs.objectbox.io/getting-started#add-objectbox-to-your-project) isn't
installed on the computer.

## Release packages

One command builds the release packages, on macOS, Windows or Linux, and puts them in `dist`:

```sh
dart run tool/build.dart android   # an APK for each architecture and a universal one
dart run tool/build.dart ios       # an .ipa, only on a Mac
```

| To build | You need |
|---|---|
| Both | Flutter 3.50.4 or above |
| Android | JDK 17 or above, Android SDK 36 (Gradle downloads the rest) |
| iOS | A Mac with Xcode 16 or above and CocoaPods 1.16.2 or above |

No certificate is needed:

- **Android**: the APKs can be installed on phones, tablets and Android TV. They are signed with the
  debug key of the computer, `.android/debug.keystore` in the folder of the user. An APK updates the
  installed app only if the key is the same, so build all the releases on the same computer and keep a copy
  of that file in a safe place, out of the repository. The build number in `pubspec.yaml` also has to grow
  at every release. Many TVs need the `armeabi-v7a` APK; if in doubt, the universal one works on every
  device. `--unsigned` leaves the signature out.
- **iOS**: the `.ipa` has no signature. Install it with a tool that signs it with your Apple ID, like
  AltStore or Sideloadly, or open `ios/Runner.xcworkspace` in Xcode, choose your team and run the app on
  your iPhone.

The Dart code is obfuscated, and its debug symbols are kept out of the packages to make them smaller. They
are saved in `symbols/<version>`, with a file for each architecture, and Git ignores them. Keep the ones of
every version you publish: without them, the errors of that version can't be read. To read one, save it in
a text file and run:

```sh
flutter symbolize -i error.txt -d symbols/2.0.3/app.android-arm64.symbols
```

The other options are in `dart run tool/build.dart --help`.

The *Build* workflow on GitHub runs the tests and builds the `.ipa`, only when you ask for it. The APKs of the
releases are built on your computer, so GitHub builds them only if you choose it in *Run workflow*, to try
them. The packages are at the bottom of the page of the run. To start it:

- write `[run ci]` in the message of the last commit of a push; or
- in the *Actions* tab, choose *Build* and then *Run workflow*.

Otherwise, run `flutter analyze` and `flutter test` on your computer.

## Disclaimer

This app is made only for fun and for learning flutter and the process of make a mobile application,
if this app violate some copyrights you should contact me so i can remove this application.

