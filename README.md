# Kaizen Kotoba (改善 言葉)

Android home-screen widget that shows a random Japanese word with its kana reading, romaji and English meaning.

## Behavior

- Shows one word: kanji or kana, then kana reading (hidden for kana-only words), romaji and English meaning
- Tap the widget for a new word
- A new word also appears automatically about every 30 minutes (Android's minimum for `updatePeriodMillis`)
- Never repeats the same word twice in a row
- Resizable, default 3x2 cells
- 444 words included (JLPT N5 to N2 vocabulary, daily phrases, idioms and a few culture terms)

## Build

1. Open this folder in Android Studio (Koala or newer) and let Gradle sync. The Gradle wrapper is included
2. Run the `app` configuration on a device or emulator (API 24+)
3. Long-press the home screen, open Widgets, add Kaizen Kotoba. The app screen also has an "Add widget to home screen" button on Android 8+

Command line: `./gradlew assembleDebug` produces `app/build/outputs/apk/debug/app-debug.apk`

## Add or edit words

Edit `app/src/main/assets/words.txt`. One word per line:

```
word|kana|romaji|meaning|level
```

For kana-only words repeat the word in the kana column. Lines starting with `#` are ignored. No code change needed.

## Structure

- `WordRepository.kt` loads the list and picks a random word
- `WordWidgetProvider.kt` renders the widget and handles taps
- `MainActivity.kt` setup screen with the pin-widget button
- `res/layout/widget_word.xml` and `res/values/colors.xml` control the look

## Status

Not compiled yet: the workspaces it was written and reviewed in have no access to Google's Android build servers, so the first Gradle sync and build is the real test.

Reviewed and validated so far:
- All XML files parse
- Word list: 444 entries, 5 fields each, no duplicates, every romaji checked against its kana and every kana reading checked against its kanji
- Long entries (idioms, よろしくお願いします) shrink to fit instead of clipping (Android 8+)
- Empty or broken `words.txt` shows a fallback word instead of crashing the widget
- CI workflow sets the executable bit on `gradlew`, which is lost when files are uploaded through the GitHub web UI

## Open decisions

- Content input (manual entry or CSV/Anki import) was left for later
- The `level` column is loaded but not shown or used for filtering yet
- Package ID is `com.kaizenkotoba`; change it if you publish under your own namespace

## Build from the terminal (Arch / Omarchy)

```
./build.sh              # debug APK, saved as KaizenKotoba-debug.apk
./build.sh --install    # build and install on a USB-connected phone
```

The first run installs a JDK and the Android SDK (about 1.5 GB), so it takes a while. Later runs are fast.

## Build without Android Studio

Push this folder to a GitHub repository. The workflow in `.github/workflows/build.yml` builds the debug APK. Download `app-debug.apk` from the Artifacts section of the finished run under the Actions tab, then install it on your phone (allow installs from unknown sources).

## Release on GitHub

`.github/workflows/release.yml` builds a signed release APK and publishes it as a GitHub Release whenever you push a version tag.

One-time setup:
1. Add 4 repository secrets under Settings > Secrets and variables > Actions: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`
2. Keep the keystore (`.jks`) and its passwords backed up outside the repo. Every future update must be signed with the same key or it will not install over the old version

To make your own keystore instead:

```
keytool -genkeypair -v -keystore release.jks -storetype PKCS12 -alias kaizenkotoba -keyalg RSA -keysize 4096 -validity 10000
base64 -w0 release.jks   # paste the output into KEYSTORE_BASE64
```

Publish a version:

```
git tag v1.0.0
git push origin v1.0.0
```

Or on GitHub: Releases > Draft a new release > choose a new tag like `v1.0.0` > Publish. The workflow attaches `KaizenKotoba-v1.0.0.apk` to the release after a few minutes. The version name comes from the tag and the version code from the run number, so each release installs over the previous one.
