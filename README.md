# Miru Anime

Miru Anime is made with Flutter with the porpoise for viewing sub or dub italian anime.
The main target of the application is the iOS platform (15.6 or above) but it work with completely fine 
also with android (Android 7.0 or above).

## Features: 

Remember that's built with the idea to support only iOS 15.6 or Android 7.0 and above and for reduce 
the installation space, but if you want to install on old device you can clone build on your own with 
Xcode or Android Studio and change the target version; Maybe you will need to change some plugin setup.

This app support video's download (with .mp4 type, not .m3u8) so if you desire to download video
you should activate notifications to know about the download status.
When the download is completed you should find the file on the Miru Anime's folder inside "iPhone" folder on
iOS Phones or in the Download folder on Android 10 or above or inside the app's folder (org.loli.miruAnime) 
on "Android" folder if the user has android 8.0, 8.1 or 9.

The app has also a built-in database with Objectbox so the user can add anime that he is watching,
the db contains the last episode watched and if the user has finished it. (But you should only to keep track
of the anime you currently watching and then save your progress in another app or site, like MyAnimeList,
because app upgrade might corrupt the db).

#### Current features:

- Support Animeworld (italian website)
- Download anime if the video is .mp4
- Internal database
- Share link of anime
- Open video with external app or built-in video player
- Support Anilist and MyAnimeList to save anime progress
- Anime cast info

### Development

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

### Release packages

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
  debug key of the project, which is always the same, so a new build updates the installed one. Many TVs
  need the `armeabi-v7a` APK; if in doubt, the universal one works on every device. `--unsigned` leaves the signature out.
- **iOS**: the `.ipa` has no signature. Install it with a tool that signs it with your Apple ID, like
  AltStore or Sideloadly, or open `ios/Runner.xcworkspace` in Xcode, choose your team and run the app on
  your iPhone.

The other options are in `dart run tool/build.dart --help`.

The *Build* workflow on GitHub runs the same command for both systems, on pull requests and `v*` tags.
You can also start it from the *Actions* tab. The packages are at the bottom of the page of the run. If
you build on your computer, you can skip it:

- for one push, write `[skip ci]` in the message of its last commit;
- for all of them, add a variable named `SKIP_BUILD` with the value `true` in *Settings > Secrets and
  variables > Actions > Variables*. The builds started by hand still work.

### How the app looks like:
 
iOS Platform           |  Android Platform  
:-------------------------:|:-------------------------:
![](images/IMG_0141.PNG)  |  ![](images/Screenshot_20220327-165248.jpg)
![](images/IMG_0142.PNG)  |  ![](images/Screenshot_20220327-165456.jpg)
![](images/IMG_0143.PNG)  |  ![](images/Screenshot_20220327-165518.jpg)
![](images/IMG_0144.PNG)  |  ![](images/Screenshot_20220327-165544.jpg)
![](images/IMG_0145.PNG)  |  ![](images/Screenshot_20220327-165528.jpg)
![](images/IMG_0146.PNG)  |  ![](images/Screenshot_20220327-165625.jpg)

### Disclaimer

This app is made only for fun and for learning flutter and the process of make a mobile application,
if this app violate some copyrights you should contact me so i can remove this application.

