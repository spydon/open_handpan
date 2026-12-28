import '../audio/note_input.dart' show audioLogging;
import '../curriculum/models.dart';

enum LessonStatus { locked, unlocked, completed }

/// Pure rules deciding which lessons can be played.
///
/// - A section is complete when its checkpoint has at least one star.
/// - The first section is always unlocked; any other section is unlocked when
///   the previous section is complete.
/// - Inside an unlocked section a lesson is unlocked when it is the first one
///   or the previous lesson has at least one star. All lessons of a complete
///   section are unlocked.
/// - The checkpoint of the first locked section can be played to "test out"
///   of that section.
class UnlockRules {
  UnlockRules(this.curriculum, this.stars);

  final Curriculum curriculum;
  final Map<String, int> stars;

  int starsFor(String lessonId) => stars[lessonId] ?? 0;

  bool isSectionComplete(Section section) =>
      starsFor(section.checkpoint.id) > 0;

  bool isSectionUnlocked(Section section) {
    if (audioLogging) return true;
    final sections = curriculum.sections;
    final index = sections.indexOf(section);
    if (index <= 0) return true;
    return isSectionComplete(sections[index - 1]);
  }

  /// Whether any lesson of the section can be played: it is unlocked, or it
  /// was completed (e.g. by testing out of it).
  bool isSectionOpen(Section section) =>
      isSectionUnlocked(section) || isSectionComplete(section);

  /// The first section that is neither unlocked nor complete, which can be
  /// tested out of.
  Section? get testOutSection {
    for (final s in curriculum.sections) {
      if (!isSectionOpen(s)) return s;
    }
    return null;
  }

  LessonStatus status(Lesson lesson) {
    final section = curriculum.sectionOfLesson(lesson.id)!;
    if (starsFor(lesson.id) > 0) return LessonStatus.completed;
    if (audioLogging) return LessonStatus.unlocked;
    if (isSectionComplete(section)) return LessonStatus.unlocked;
    if (!isSectionUnlocked(section)) return LessonStatus.locked;
    final index = section.lessons.indexOf(lesson);
    if (index == 0) return LessonStatus.unlocked;
    return starsFor(section.lessons[index - 1].id) > 0
        ? LessonStatus.unlocked
        : LessonStatus.locked;
  }

  bool canPlay(Lesson lesson) {
    if (status(lesson) != LessonStatus.locked) return true;
    return lesson.isCheckpoint && testOutSection?.checkpoint.id == lesson.id;
  }

  /// The next lesson the player should take.
  Lesson? get nextLesson {
    for (final section in curriculum.sections) {
      if (isSectionComplete(section) || !isSectionUnlocked(section)) continue;
      for (final lesson in section.lessons) {
        if (status(lesson) == LessonStatus.unlocked) return lesson;
      }
    }
    return null;
  }
}
