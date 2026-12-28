// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Open Handpan';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count day streak',
      one: '1 day streak',
      zero: 'No streak yet',
    );
    return '$_temp0';
  }

  @override
  String totalStars(int count) {
    return '$count stars';
  }

  @override
  String get practiceHub => 'Practice weak spots';

  @override
  String get practiceHubSubtitle =>
      'Exercises built from the notes you miss most';

  @override
  String get settings => 'Settings';

  @override
  String unitLabel(String letter) {
    return 'Unit $letter';
  }

  @override
  String get start => 'Start';

  @override
  String get startLesson => 'Start lesson';

  @override
  String get testOut => 'Test out';

  @override
  String get testOutExplanation =>
      'Pass this checkpoint to skip ahead to the next section.';

  @override
  String get locked => 'Locked';

  @override
  String get lockedExplanation =>
      'Finish the previous lesson to unlock this one.';

  @override
  String get checkpoint => 'Checkpoint';

  @override
  String get continueButton => 'Continue';

  @override
  String get retry => 'Try again';

  @override
  String get skip => 'Skip';

  @override
  String get quitLessonTitle => 'Leave the lesson?';

  @override
  String get quitLessonBody => 'Your progress in this lesson will be lost.';

  @override
  String get quit => 'Leave';

  @override
  String get stay => 'Stay';

  @override
  String get findNoteInstruction => 'Play the highlighted note';

  @override
  String get sequenceInstruction => 'Play the notes in order';

  @override
  String get memoryShowInstruction => 'Memorise the pattern…';

  @override
  String get memoryPlayInstruction => 'Now play it from memory';

  @override
  String get earInstruction => 'Listen, then play what you heard';

  @override
  String get rhythmInstruction => 'Play along with the moving line';

  @override
  String improviseInstruction(int count) {
    return 'Improvise $count notes using the highlighted fields';
  }

  @override
  String get improviseStartOn => 'Start on the glowing note.';

  @override
  String get improviseEndOn => 'End on the ding.';

  @override
  String get improviseEndOnNote => 'End on the marked note.';

  @override
  String get hearExample => 'Hear it';

  @override
  String get hearAgain => 'Hear again';

  @override
  String get listening => 'Listening…';

  @override
  String get phonePlaying => 'Listen…';

  @override
  String get countIn => 'Get ready…';

  @override
  String bpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get correct => 'Nicely done';

  @override
  String get almost => 'Keep going';

  @override
  String exerciseResult(int correct, int total) {
    return '$correct of $total right';
  }

  @override
  String get dynamicsHint => 'Accents louder, ghost notes softer';

  @override
  String get lessonComplete => 'Lesson complete';

  @override
  String get lessonFailed => 'Not quite yet';

  @override
  String get lessonFailedBody =>
      'You need 60% to pass. Take a breath and try again.';

  @override
  String accuracy(int percent) {
    return '$percent% accuracy';
  }

  @override
  String get perfectRun => 'A perfect run!';

  @override
  String get threeStarHint => 'Play it without a single miss for three stars.';

  @override
  String get micDenied => 'Microphone access is needed to hear your handpan.';

  @override
  String get micError => 'The microphone could not be started.';

  @override
  String get tapHint => 'Tap mode is on: you can also tap the fields.';

  @override
  String get calibrationTitle => 'Set up your handpan';

  @override
  String get calibrationIntro =>
      'Open Handpan listens to your handpan through the microphone. Let\'s learn how yours sounds. Place the phone about an arm\'s length from the instrument.';

  @override
  String get calibrationQuiet => 'Stay quiet for a moment…';

  @override
  String get calibrationStrike =>
      'Strike this note three times, one at a time, with a normal stroke';

  @override
  String get calibrationHeard => 'Got it';

  @override
  String get calibrationRetry =>
      'That didn\'t sound like this note. Try again.';

  @override
  String get calibrationTak => 'Now tap the shell (not a note) three times';

  @override
  String calibrationTakCount(int count) {
    return '$count of 3';
  }

  @override
  String get calibrationDone => 'All set!';

  @override
  String calibrationTuning(String hz) {
    return 'Your handpan is tuned to about A = $hz Hz.';
  }

  @override
  String calibrationOffNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notes sounded off from a D Kurd. If your scale is different, results may be unreliable.',
      one: 'One note sounded off from a D Kurd. If your scale is different, results may be unreliable.',
    );
    return '$_temp0';
  }

  @override
  String get calibrationSkip => 'Skip for now';

  @override
  String get calibrationBanner =>
      'Calibrate the microphone for better note detection';

  @override
  String get begin => 'Begin';

  @override
  String get save => 'Save';

  @override
  String get exampleSounds => 'Example sounds';

  @override
  String get exampleSoundsSubtitle =>
      'Let the phone play notes when you ask for an example';

  @override
  String get countInSound => 'Metronome clicks';

  @override
  String get countInSoundSubtitle =>
      'Audible clicks before rhythm exercises, and throughout the first ones';

  @override
  String get tapInput => 'Tap input';

  @override
  String get tapInputSubtitle =>
      'Tap the fields on screen instead of playing (for testing)';

  @override
  String get sensitivity => 'Detection sensitivity';

  @override
  String get sensitivitySubtitle =>
      'Lower it if quiet sounds or ringing notes count as strikes, raise it if soft strikes are missed';

  @override
  String get inputLatency => 'Microphone latency';

  @override
  String inputLatencySubtitle(int ms) {
    return '$ms ms. Only used when the phone can\'t hear its own clicks, e.g. with headphones. Raise it if you\'re always judged late.';
  }

  @override
  String get recalibrate => 'Calibrate again';

  @override
  String get tuner => 'Note detector';

  @override
  String get tunerSubtitle => 'See what the app hears';

  @override
  String get resetProgress => 'Reset progress';

  @override
  String get resetProgressConfirm => 'This removes all stars and your streak.';

  @override
  String get reset => 'Reset';

  @override
  String get cancel => 'Cancel';

  @override
  String get instrument => 'Instrument';

  @override
  String get practiceEmpty =>
      'Play a few lessons first so we know what to practise.';

  @override
  String get setupTitle => 'Your handpan';

  @override
  String get setupIntro =>
      'Tell us about your D Kurd so the diagrams match what you see in front of you.';

  @override
  String get setupNoteCount => 'How many notes does it have?';

  @override
  String get setupNoteCountHint => 'Count the ding in the middle too.';

  @override
  String setupNotes(int count) {
    return '$count notes';
  }

  @override
  String get setupOrientation => 'How is it turned towards you?';

  @override
  String get setupSingleTowardsYou => 'One note towards you';

  @override
  String get setupPairTowardsYou => 'Two notes towards you';

  @override
  String get setupYou => 'You';

  @override
  String get setupContinue => 'Continue';

  @override
  String get setupChangeWarning =>
      'Stars and calibration are kept separately for each number of notes.';

  @override
  String lessonNodeLabel(String title, String status) {
    return '$title, $status';
  }

  @override
  String get lessonOpen => 'Ready to play';

  @override
  String get handpanDiagram => 'Handpan diagram';

  @override
  String get about => 'About';
}
