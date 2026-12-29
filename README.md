<p align="center">
  <img src="assets/icon/logo.png" alt="Open Handpan logo" width="160">
</p>

<h1 align="center">Open Handpan</h1>

A free and open source handpan practice app. Open Handpan is a calm,
Duolingo-style course: you play your real instrument and the phone
**listens** to check that you play the right notes, in time. You never tap
the phone while practising.

It has no ads, no accounts and no subscriptions. Your progress stays on your
device. Contributions are welcome: new lessons, songs, scales, translations
and better note detection.

- Lessons are grouped into sections and units that get harder step by step.
- Each lesson gives 1–3 stars. You only get 3 if you play it without a miss.
- Every unit ends with a song that is taught phrase by phrase.
- There is a daily streak and a practice hub built from the notes you miss most.

Only the **D Kurd** is supported for now, with **9 or 10 notes**
(D3 | A3 B♭3 C4 D4 E4 F4 G4 A4, plus C5 on the 10-note), turned with either one
note or two notes towards you. You pick these on first launch or in settings.
See [CHECKLIST.md](CHECKLIST.md) for what is implemented and what is planned.

## Running

```sh
flutter pub get
flutter run -d chrome   # or an Android device
```

On first launch the app asks which D Kurd you have (9 or 10 notes, and how it
is turned), then asks you to calibrate: stay quiet for two seconds, strike
every note once, then tap the shell three times.

Without a handpan you can turn on **Settings → Tap input** (on by default in
debug builds) and tap the fields on screen. **Settings → Note detector** shows
what the microphone hears.

## How note detection works

`lib/audio/` contains the pipeline:

1. `OnsetAnalyzer` finds strikes with a spectral-flux onset detector.
2. For each strike it subtracts the spectrum before the onset from the
   spectrum after it, so only the energy *added* by the strike remains.
   Handpan notes ring for a long time, so without this every new note would
   look like a mix of all the notes before it.
3. `NoteClassifier` compares that spectrum with templates of the 9 or 10 notes
   of the scale (fundamental, octave and compound fifth). Calibration replaces
   the templates with recordings of your instrument. Because the answer is
   limited to the notes the instrument has, it doesn't make the octave
   errors a free pitch tracker would (e.g. the D3 ding vs D4).
4. A broadband attack without a tonal match is a percussive hit (tak).

## Project layout

```text
lib/
  audio/          microphone, onset detection, classification, sounds (flutter_soloud)
  calibration/    calibration flow and stored profile
  curriculum/     models, pattern DSL, song build-up generator, scoring
    content/      the D Kurd 10 curriculum, one file per unit (adapted for 9 notes)
  features/       screens: home path, lesson player, results, calibration, settings, tuner, practice
  instrument/     scale model, D Kurd 9/10 layouts and the instrument setup
  practice/       practice lesson generator
  progress/       stars, streak, unlock rules, mistake history (shared_preferences)
  widgets/        handpan diagram, tab and staff notation, mic status
assets/icon/      the handpan photo the app icons are made from
tool/             generate_icons.py and generate_feature_graphic.py: app icons
                  and Play Store images (need Pillow)
screenshots/      Play Store phone screenshots: `flutter test screenshots/`
                  writes them to screenshots/images/
```

## Tests

```sh
flutter test
```

The detector tests use synthesised handpan tones. They have not yet been
checked against recordings of a real instrument.

## Releasing

CI (`.github/workflows/ci.yml`) analyzes and tests every push and pull request,
and checks that new commits follow
[Conventional Commits](https://www.conventionalcommits.org) (`feat: …`,
`fix(audio): …`, `docs: …`, `feat!: …` for breaking changes). Enable the same
check locally with:

```sh
git config core.hooksPath .githooks
```

The hook also rejects AI attribution, such as `Co-Authored-By: Claude`
trailers, which a separate workflow checks for in pull requests.

Releases are cut with [Melos](https://melos.invertase.dev), which picks the next
version from the commits since the last tag, updates `pubspec.yaml` and
`CHANGELOG.md`, commits and tags `vX.Y.Z`:

```sh
dart pub global activate melos
melos version --yes
git push --follow-tags origin main
```

The pushed tag starts `.github/workflows/release.yml`, which checks the code and:

- builds a signed app bundle and APK (kept as workflow artifacts) and uploads
  the bundle to Google Play, with the version's features and fixes from
  `CHANGELOG.md` as release notes (`tool/play_release_notes.py`),
- deploys the web app to <https://spydon.github.io/open_handpan/>,
- creates a GitHub Release for the tag with the version's `CHANGELOG.md`
  section and the APK.

The version comes from the tag; the Android version code is
`major * 10000 + minor * 100 + patch`.

Repository secrets and variables:

| Name | What it is |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Upload keystore, base64 encoded |
| `ANDROID_KEYSTORE_PASSWORD` | Its store and key password |
| `ANDROID_KEY_ALIAS` | Key alias in the keystore |
| `PLAY_SERVICE_ACCOUNT_JSON` | Google Play service account key; without it the Play upload is skipped |
| `PLAY_TRACK` (variable) | Play track(s), comma-separated, default `internal` |
| `PLAY_RELEASE_STATUS` (variable) | `draft` (default, needed until the app is published) or `completed` |

For signed release builds locally, create `android/key.properties` (ignored by
git) with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.

## Licenses

Code: MIT (see [LICENSE](LICENSE)). The Bravura music font
(`assets/fonts/Bravura.otf`) is © Steinberg Media Technologies GmbH under the
SIL Open Font License 1.1 (`assets/fonts/Bravura-OFL.txt`).
