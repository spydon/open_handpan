# Open Handpan: implementation checklist

Tracks what is implemented (`[x]`) and what is not yet (`[ ]`). Update it in
the same change that implements (or removes) something.

## Foundation
- [x] Flutter project (Android + Web), `material_ui`, lints
- [x] Riverpod for state, go_router for navigation
- [x] Calm theme (sand/sage/teal, light + dark), gradient background
- [x] Localisation set up with ARB (`lib/l10n/app_en.arb`), English only
- [ ] Curriculum texts (lesson titles, instructions) localisable (they are Dart strings today)
- [ ] App icon and splash screen

## Instrument model
- [x] Scale model where notes are referred to by index (0 = ding), not pitch
- [x] D Kurd 10 (D3 | A3 B♭3 C4 D4 E4 F4 G4 A4 C5) with zig-zag layout
- [x] D Kurd 9 (same without C5); its path is the D Kurd 10 path with C5 dropped from runs and moved down an octave in rhythms and songs
- [x] Instrument setup on first launch and in settings: 9 or 10 notes, one or two notes towards you
- [x] Progress and calibration stored per note count

## Audio detection
- [x] Microphone PCM stream via `record` (Android `mic` source, since `unprocessed` is silent on some phones; web), restarted when the stream ends
- [x] Onset detection (SuperFlux-style spectral flux, masking, min interval)
- [x] "Added energy" spectrum (post − pre onset), so ringing notes don't confuse detection
- [x] Constrained classifier: matches the 9 or 10 known notes (fundamental, octave, compound fifth), avoiding octave errors
- [x] Tak (percussive hit) detection from the attack spectrum
- [x] Loudness per strike (for dynamics and ghost notes)
- [x] Re-strike tolerance (same note again while it still rings)
- [x] Mic is muted while the phone plays sound
- [x] Mic timestamps mapped to the app clock; latency setting for rhythm
- [x] Unit tests on synthesised handpan audio (all notes, octave pairs, rolls, ghosts, taks, 432 Hz, random melodies)
- [ ] Verified with a real D Kurd on an Android phone
- [ ] Verified with a real D Kurd in Chrome (web)
- [ ] Automatic latency calibration (play along to clicks)
- [ ] Run detection in an isolate / web worker if it's too slow on low-end phones

## Calibration
- [x] Guided flow: noise floor → strike every note → tap the shell 3×
- [x] Per-note pitch offsets and recorded spectral templates
- [x] Reference tuning estimate (e.g. A = 432 Hz) and "doesn't sound like a D Kurd" warning
- [x] Shown on first launch, can be skipped, and repeated from settings
- [x] Note detector (tuner) screen showing what the app hears

## Lesson engine
- [x] Find the note
- [x] Play a sequence (with optional hand guidance)
- [x] Memory (sequence shown briefly, then hidden)
- [x] Sight-reading (staff only)
- [x] Ear training (the phone plays, the player repeats)
- [x] Rhythm / play-along with a visual metronome, audible count-in, timing windows
- [x] Dynamics (accents and ghost notes), scored relative to normal hits
- [x] Taks in rhythm exercises
- [x] Improvisation (allowed notes, start/end rules)
- [x] Hands-free flow: exercises advance and rhythm exercises start by themselves
- [x] "Hear it" example sounds (flutter_soloud, synthesised handpan tone)
- [ ] Audible metronome *during* play (needs echo cancellation or click-aware gating)
- [ ] Re-try a missed exercise at the end of the lesson (like Duolingo)

## Scoring and stars
- [x] 3★ = 100%, 2★ ≥ 85%, 1★ ≥ 60%, < 60% = fail and retry
- [x] Only the first attempt of each note counts
- [x] Best result per lesson is kept

## Progression
- [x] Linear path: a lesson unlocks with ≥1★ on the previous one
- [x] Every section ends with a checkpoint that unlocks the next section
- [x] Test out: the next locked section's checkpoint can be played early
- [x] Path home screen with units, sections, winding lesson nodes, star counts

## Streak
- [x] Daily streak (lesson with ≥1★ or a practice session), longest streak
- [x] Streak flame on the home screen
- [x] One streak shared by all instruments (stars and calibration are per note count)

## Practice hub
- [x] Per-note and per-transition miss history
- [x] Practice lesson generated from the weakest notes and transitions (no stars, counts for the streak)

## UI
- [x] Top-down handpan diagram (CustomPainter) with target/upcoming/correct/wrong marks and tap input
- [x] Handpan tab notation (coloured field numbers, D = ding, T = tak, hands, accents, ghosts) used from the start
- [x] Rhythm tab with bars, count line (1 + 2 + …), playhead and live hit colouring
- [x] Field numbers on the handpan diagram, arrows for the order of the next notes
- [x] Staff notation, only from sight-reading on (Bravura/SMuFL, treble clef 8vb, ledger lines, flats, accents, ghost brackets, taks, hands)
- [x] Rhythm staff with playhead, bar lines and live hit colouring
- [x] Result screen with animated stars
- [x] Settings: instrument, example sounds, count-in clicks, tap input, detection sensitivity, mic latency, recalibrate, tuner, reset progress, licenses
- [ ] Mascot / richer celebrations
- [ ] Onboarding explaining the handpan layout and how to hold the phone

## Curriculum (D Kurd 10)
### Unit A: Foundations
- [x] 1 Meet your handpan
- [x] 2 The scale
- [x] 3 Patterns
- [x] 4 Rhythm basics
- [x] 🎵 Hot Cross Buns
### Unit B: Coordination
- [x] 6 Hand independence
- [x] 7 Cross-body reach
- [x] 8 Doubles & rolls
- [x] 9 Memory
- [x] 🎵 Ode to Joy (in C, which fits the handpan)
### Unit C: Sound & touch
- [x] 11 Dynamics
- [x] 12 Percussive hits (taks)
- [x] 13 Ghost notes
- [x] 🎵 Drunken Sailor (accents and taks)
### Unit D: Time, ear & reading
- [x] 15 Triplets & syncopation
- [x] 16 Time signatures & odd meters
- [x] 17 Ear training
- [x] 18 Sight-reading
- [x] 🎵 Amazing Grace (3/4, learned by ear, performed from the staff)
### Unit E: Music
- [x] 20 Melodies & grooves
- [x] 21 Improvisation
- [x] 22 Endurance / flow
- [x] 🎵 Kurd Tide (original capstone)
### Songs
- [x] Song model with phrases; build-up lessons generated (meet → phrases → joins → halves → slow run → performance)
- [ ] Play-test every lesson on a real handpan and tune tempos/difficulty

## Platforms
- [x] Android: microphone permission, builds
- [x] Web: flutter_soloud WASM loader in `index.html`, `flutter build web` succeeds
- [ ] Android release signing and store listing
- [ ] Web hosting

## Testing
- [x] Audio detection tests (synthesised signals)
- [x] Scoring, rhythm/dynamics/improvisation judging
- [x] Streak, unlock rules, mistake stats
- [x] Curriculum validation (ids, checkpoints, note ranges, songs)
- [x] Widget tests driving whole lessons through simulated input
- [ ] Recorded real-handpan test fixtures for the detector

## Release
- [x] CI: analyze and test on every push and pull request
- [x] Release workflow on version tags: signed app bundle and APK
- [x] Web app deployed to GitHub Pages
- [x] Google Play upload (internal track) when the service account secret is set
- [ ] Play Console app created, first bundle uploaded by hand, service account added
- [ ] Store listing (description, screenshots, privacy policy)

## Follow-ups
- [ ] **Support other handpan scales.** Scale picker, per-scale curriculum (content is already index-based). 9/10-note D Kurd is done. Comes first among the follow-ups.
- [ ] Bottom notes / mutant layouts
- [ ] Harmonics technique section
- [ ] Slaps / muted notes section
- [ ] iOS
- [ ] Desktop
- [ ] Cloud sync and accounts (the progress repository is already an interface)
- [ ] XP and daily goal
- [ ] Practice reminders (notifications)
- [ ] Achievements
- [ ] Note-name notation option on the diagram
- [ ] More languages
- [ ] Backing tracks
- [ ] Adaptive difficulty
