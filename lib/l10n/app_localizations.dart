import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Open Handpan'**
  String get appTitle;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No streak yet} =1{1 day streak} other{{count} day streak}}'**
  String streakDays(int count);

  /// No description provided for @totalStars.
  ///
  /// In en, this message translates to:
  /// **'{count} stars'**
  String totalStars(int count);

  /// No description provided for @practiceHub.
  ///
  /// In en, this message translates to:
  /// **'Practice weak spots'**
  String get practiceHub;

  /// No description provided for @practiceHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Exercises built from the notes you miss most'**
  String get practiceHubSubtitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit {letter}'**
  String unitLabel(String letter);

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @startLesson.
  ///
  /// In en, this message translates to:
  /// **'Start lesson'**
  String get startLesson;

  /// No description provided for @testOut.
  ///
  /// In en, this message translates to:
  /// **'Test out'**
  String get testOut;

  /// No description provided for @testOutExplanation.
  ///
  /// In en, this message translates to:
  /// **'Pass this checkpoint to skip ahead to the next section.'**
  String get testOutExplanation;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @lockedExplanation.
  ///
  /// In en, this message translates to:
  /// **'Finish the previous lesson to unlock this one.'**
  String get lockedExplanation;

  /// No description provided for @checkpoint.
  ///
  /// In en, this message translates to:
  /// **'Checkpoint'**
  String get checkpoint;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @quitLessonTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the lesson?'**
  String get quitLessonTitle;

  /// No description provided for @quitLessonBody.
  ///
  /// In en, this message translates to:
  /// **'Your progress in this lesson will be lost.'**
  String get quitLessonBody;

  /// No description provided for @quit.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get quit;

  /// No description provided for @stay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get stay;

  /// No description provided for @findNoteInstruction.
  ///
  /// In en, this message translates to:
  /// **'Play the highlighted note'**
  String get findNoteInstruction;

  /// No description provided for @sequenceInstruction.
  ///
  /// In en, this message translates to:
  /// **'Play the notes in order'**
  String get sequenceInstruction;

  /// No description provided for @memoryShowInstruction.
  ///
  /// In en, this message translates to:
  /// **'Memorise the pattern…'**
  String get memoryShowInstruction;

  /// No description provided for @memoryPlayInstruction.
  ///
  /// In en, this message translates to:
  /// **'Now play it from memory'**
  String get memoryPlayInstruction;

  /// No description provided for @earInstruction.
  ///
  /// In en, this message translates to:
  /// **'Listen, then play what you heard'**
  String get earInstruction;

  /// No description provided for @rhythmInstruction.
  ///
  /// In en, this message translates to:
  /// **'Play along with the moving line'**
  String get rhythmInstruction;

  /// No description provided for @improviseInstruction.
  ///
  /// In en, this message translates to:
  /// **'Improvise {count} notes using the highlighted fields'**
  String improviseInstruction(int count);

  /// No description provided for @improviseStartOn.
  ///
  /// In en, this message translates to:
  /// **'Start on the glowing note.'**
  String get improviseStartOn;

  /// No description provided for @improviseEndOn.
  ///
  /// In en, this message translates to:
  /// **'End on the ding.'**
  String get improviseEndOn;

  /// No description provided for @improviseEndOnNote.
  ///
  /// In en, this message translates to:
  /// **'End on the marked note.'**
  String get improviseEndOnNote;

  /// No description provided for @hearExample.
  ///
  /// In en, this message translates to:
  /// **'Hear it'**
  String get hearExample;

  /// No description provided for @hearAgain.
  ///
  /// In en, this message translates to:
  /// **'Hear again'**
  String get hearAgain;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get listening;

  /// No description provided for @phonePlaying.
  ///
  /// In en, this message translates to:
  /// **'Listen…'**
  String get phonePlaying;

  /// No description provided for @countIn.
  ///
  /// In en, this message translates to:
  /// **'Get ready…'**
  String get countIn;

  /// No description provided for @bpm.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM'**
  String bpm(int bpm);

  /// No description provided for @correct.
  ///
  /// In en, this message translates to:
  /// **'Nicely done'**
  String get correct;

  /// No description provided for @almost.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get almost;

  /// No description provided for @exerciseResult.
  ///
  /// In en, this message translates to:
  /// **'{correct} of {total} right'**
  String exerciseResult(int correct, int total);

  /// No description provided for @dynamicsHint.
  ///
  /// In en, this message translates to:
  /// **'Accents louder, ghost notes softer'**
  String get dynamicsHint;

  /// No description provided for @lessonComplete.
  ///
  /// In en, this message translates to:
  /// **'Lesson complete'**
  String get lessonComplete;

  /// No description provided for @lessonFailed.
  ///
  /// In en, this message translates to:
  /// **'Not quite yet'**
  String get lessonFailed;

  /// No description provided for @lessonFailedBody.
  ///
  /// In en, this message translates to:
  /// **'You need 60% to pass. Take a breath and try again.'**
  String get lessonFailedBody;

  /// No description provided for @accuracy.
  ///
  /// In en, this message translates to:
  /// **'{percent}% accuracy'**
  String accuracy(int percent);

  /// No description provided for @perfectRun.
  ///
  /// In en, this message translates to:
  /// **'A perfect run!'**
  String get perfectRun;

  /// No description provided for @threeStarHint.
  ///
  /// In en, this message translates to:
  /// **'Play it without a single miss for three stars.'**
  String get threeStarHint;

  /// No description provided for @micDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is needed to hear your handpan.'**
  String get micDenied;

  /// No description provided for @micError.
  ///
  /// In en, this message translates to:
  /// **'The microphone could not be started.'**
  String get micError;

  /// No description provided for @tapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap mode is on: you can also tap the fields.'**
  String get tapHint;

  /// No description provided for @calibrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your handpan'**
  String get calibrationTitle;

  /// No description provided for @calibrationIntro.
  ///
  /// In en, this message translates to:
  /// **'Open Handpan listens to your handpan through the microphone. Let\'s learn how yours sounds. Place the phone about an arm\'s length from the instrument.'**
  String get calibrationIntro;

  /// No description provided for @calibrationQuiet.
  ///
  /// In en, this message translates to:
  /// **'Stay quiet for a moment…'**
  String get calibrationQuiet;

  /// No description provided for @calibrationStrike.
  ///
  /// In en, this message translates to:
  /// **'Strike this note three times, one at a time, with a normal stroke'**
  String get calibrationStrike;

  /// No description provided for @calibrationHeard.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get calibrationHeard;

  /// No description provided for @calibrationRetry.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t sound like this note. Try again.'**
  String get calibrationRetry;

  /// No description provided for @calibrationTak.
  ///
  /// In en, this message translates to:
  /// **'Now tap the shell (not a note) three times'**
  String get calibrationTak;

  /// No description provided for @calibrationTakCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of 3'**
  String calibrationTakCount(int count);

  /// No description provided for @calibrationDone.
  ///
  /// In en, this message translates to:
  /// **'All set!'**
  String get calibrationDone;

  /// No description provided for @calibrationTuning.
  ///
  /// In en, this message translates to:
  /// **'Your handpan is tuned to about A = {hz} Hz.'**
  String calibrationTuning(String hz);

  /// No description provided for @calibrationOffNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One note sounded off from a D Kurd. If your scale is different, results may be unreliable.} other{{count} notes sounded off from a D Kurd. If your scale is different, results may be unreliable.}}'**
  String calibrationOffNotes(int count);

  /// No description provided for @calibrationSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get calibrationSkip;

  /// No description provided for @calibrationBanner.
  ///
  /// In en, this message translates to:
  /// **'Calibrate the microphone for better note detection'**
  String get calibrationBanner;

  /// No description provided for @begin.
  ///
  /// In en, this message translates to:
  /// **'Begin'**
  String get begin;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @exampleSounds.
  ///
  /// In en, this message translates to:
  /// **'Example sounds'**
  String get exampleSounds;

  /// No description provided for @exampleSoundsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let the phone play notes when you ask for an example'**
  String get exampleSoundsSubtitle;

  /// No description provided for @countInSound.
  ///
  /// In en, this message translates to:
  /// **'Metronome clicks'**
  String get countInSound;

  /// No description provided for @countInSoundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Audible clicks before rhythm exercises, and throughout the first ones'**
  String get countInSoundSubtitle;

  /// No description provided for @tapInput.
  ///
  /// In en, this message translates to:
  /// **'Tap input'**
  String get tapInput;

  /// No description provided for @tapInputSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the fields on screen instead of playing (for testing)'**
  String get tapInputSubtitle;

  /// No description provided for @sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Detection sensitivity'**
  String get sensitivity;

  /// No description provided for @sensitivitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lower it if quiet sounds or ringing notes count as strikes, raise it if soft strikes are missed'**
  String get sensitivitySubtitle;

  /// No description provided for @inputLatency.
  ///
  /// In en, this message translates to:
  /// **'Microphone latency'**
  String get inputLatency;

  /// No description provided for @inputLatencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms. Only used when the phone can\'t hear its own clicks, e.g. with headphones. Raise it if you\'re always judged late.'**
  String inputLatencySubtitle(int ms);

  /// No description provided for @recalibrate.
  ///
  /// In en, this message translates to:
  /// **'Calibrate again'**
  String get recalibrate;

  /// No description provided for @tuner.
  ///
  /// In en, this message translates to:
  /// **'Note detector'**
  String get tuner;

  /// No description provided for @tunerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See what the app hears'**
  String get tunerSubtitle;

  /// No description provided for @resetProgress.
  ///
  /// In en, this message translates to:
  /// **'Reset progress'**
  String get resetProgress;

  /// No description provided for @resetProgressConfirm.
  ///
  /// In en, this message translates to:
  /// **'This removes all stars and your streak.'**
  String get resetProgressConfirm;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @instrument.
  ///
  /// In en, this message translates to:
  /// **'Instrument'**
  String get instrument;

  /// No description provided for @practiceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Play a few lessons first so we know what to practise.'**
  String get practiceEmpty;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Your handpan'**
  String get setupTitle;

  /// No description provided for @setupIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us about your D Kurd so the diagrams match what you see in front of you.'**
  String get setupIntro;

  /// No description provided for @setupNoteCount.
  ///
  /// In en, this message translates to:
  /// **'How many notes does it have?'**
  String get setupNoteCount;

  /// No description provided for @setupNoteCountHint.
  ///
  /// In en, this message translates to:
  /// **'Count the ding in the middle too.'**
  String get setupNoteCountHint;

  /// No description provided for @setupNotes.
  ///
  /// In en, this message translates to:
  /// **'{count} notes'**
  String setupNotes(int count);

  /// No description provided for @setupOrientation.
  ///
  /// In en, this message translates to:
  /// **'How is it turned towards you?'**
  String get setupOrientation;

  /// No description provided for @setupSingleTowardsYou.
  ///
  /// In en, this message translates to:
  /// **'One note towards you'**
  String get setupSingleTowardsYou;

  /// No description provided for @setupPairTowardsYou.
  ///
  /// In en, this message translates to:
  /// **'Two notes towards you'**
  String get setupPairTowardsYou;

  /// No description provided for @setupYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get setupYou;

  /// No description provided for @setupContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get setupContinue;

  /// No description provided for @setupChangeWarning.
  ///
  /// In en, this message translates to:
  /// **'Stars and calibration are kept separately for each number of notes.'**
  String get setupChangeWarning;

  /// No description provided for @lessonNodeLabel.
  ///
  /// In en, this message translates to:
  /// **'{title}, {status}'**
  String lessonNodeLabel(String title, String status);

  /// No description provided for @lessonOpen.
  ///
  /// In en, this message translates to:
  /// **'Ready to play'**
  String get lessonOpen;

  /// No description provided for @handpanDiagram.
  ///
  /// In en, this message translates to:
  /// **'Handpan diagram'**
  String get handpanDiagram;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
