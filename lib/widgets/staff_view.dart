import 'package:material_ui/material_ui.dart';

import '../curriculum/models.dart';
import '../instrument/handpan_scale.dart';
import '../theme.dart';
import 'motion.dart';

enum StaffNoteState { normal, active, correct, wrong, hidden }

class StaffNote {
  const StaffNote({
    required this.note,
    required this.x,
    this.state = StaffNoteState.normal,
    this.dynamic = Dynamic.normal,
    this.hand,
  });

  /// Scale index or [tak].
  final int note;

  /// Horizontal position, 0..1.
  final double x;
  final StaffNoteState state;
  final Dynamic dynamic;
  final Hand? hand;
}

/// Staff notation in a treble clef that sounds an octave lower (8vb), so all
/// handpan notes fit with few ledger lines. Uses the SMuFL font Bravura.
class StaffView extends StatelessWidget {
  const StaffView({
    required this.scale,
    required this.notes,
    this.playhead,
    this.barLines = const [],
    this.height = 136,
    super.key,
  });

  final HandpanScale scale;
  final List<StaffNote> notes;

  /// Optional playhead position, 0..1.
  final double? playhead;

  /// Positions (0..1) of bar lines.
  final List<double> barLines;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = notes.indexWhere((n) => n.state == StaffNoteState.active);
    final color = theme.colorScheme.onSurface;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Pulsating(
        active: active >= 0,
        trigger: active,
        builder: (context, pulse) => CustomPaint(
          size: Size.infinite,
          painter: _StaffPainter(
            scale: scale,
            notes: notes,
            playhead: playhead,
            barLines: barLines,
            color: color,
            labelStyle: theme.textTheme.labelLarge ?? const TextStyle(),
            pulse: pulse,
          ),
        ),
      ),
    );
  }
}

// SMuFL code points.
const _gClef8vb = '\uE052';
const _noteheadBlack = '\uE0A4';
const _noteheadX = '\uE0A9';
const _flat = '\uE260';
const _accent = '\uE4A0';
const _parenLeft = '\uE0F5';
const _parenRight = '\uE0F6';

/// Diatonic letter index (C=0..B=6) and flat flag for each pitch class.
const _spelling = <(int, bool)>[
  (0, false), (1, true), (1, false), (2, true), (2, false), (3, false), //
  (4, true), (4, false), (5, true), (5, false), (6, true), (6, false),
];

class _StaffPainter extends CustomPainter {
  _StaffPainter({
    required this.scale,
    required this.notes,
    required this.playhead,
    required this.barLines,
    required this.color,
    required this.labelStyle,
    required this.pulse,
  });

  final HandpanScale scale;
  final List<StaffNote> notes;
  final double? playhead;
  final List<double> barLines;
  final Color color;
  final TextStyle labelStyle;

  /// How far the active note is into its pulse, 0..1.
  final double pulse;

  /// Steps above the bottom staff line (E4 written = E3 sounding).
  int _step(int midi) {
    final written = midi + 12;
    final (letter, _) = _spelling[written % 12];
    final diatonic = (written ~/ 12 - 1) * 7 + letter;
    return diatonic - (4 * 7 + 2);
  }

  void _glyph(Canvas canvas, String glyph, Offset at, double size, Color c) {
    final painter = TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(
          fontFamily: 'Bravura',
          fontSize: size,
          color: c,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // SMuFL glyphs have their origin on the baseline; TextPainter paints
    // from the top of the line box (font size * ascent).
    painter.paint(
      canvas,
      at -
          Offset(
            0,
            painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
          ),
    );
  }

  Color _stateColor(StaffNoteState state) => switch (state) {
    StaffNoteState.normal => color,
    StaffNoteState.active => Color.lerp(AppColors.target, color, 0.4 * pulse)!,
    StaffNoteState.correct => AppColors.correct,
    StaffNoteState.wrong => AppColors.wrong,
    StaffNoteState.hidden => Colors.transparent,
  };

  @override
  void paint(Canvas canvas, Size size) {
    // Room above the staff for the highest notes' ledger lines and accents,
    // and below it for the ding and hand letters.
    final space = size.height / 11.5;
    final bottom = space * 8;
    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var i = 0; i < 5; i++) {
      final y = bottom - i * space;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    final fontSize = space * 4;
    _glyph(
      canvas,
      _gClef8vb,
      Offset(space * 0.3, bottom - space),
      fontSize,
      color,
    );

    final left = space * 6;
    final width = size.width - left - space * 2.5;
    double xOf(double x) => left + x * width;

    for (final bar in barLines) {
      canvas.drawLine(
        Offset(xOf(bar), bottom),
        Offset(xOf(bar), bottom - 4 * space),
        linePaint,
      );
    }

    for (final n in notes) {
      if (n.state == StaffNoteState.hidden) continue;
      final c = _stateColor(n.state);
      final x = xOf(n.x);
      final grow = n.state == StaffNoteState.active ? 1 + 0.35 * pulse : 1.0;
      if (n.note == tak) {
        // Percussive hit: x notehead on the top space.
        _glyph(
          canvas,
          _noteheadX,
          Offset(x - space * 0.6 * grow, bottom - 3.5 * space),
          fontSize * grow,
          c,
        );
      } else {
        final midi = scale[n.note].midi;
        final step = _step(midi);
        final y = bottom - step * space / 2;
        // Ledger lines.
        final ledger = Paint()
          ..color = color.withValues(alpha: 0.6)
          ..strokeWidth = 1;
        for (var s = 10; s <= step; s += 2) {
          final ly = bottom - s * space / 2;
          canvas.drawLine(
            Offset(x - space * 0.9, ly),
            Offset(x + space * 0.9, ly),
            ledger,
          );
        }
        for (var s = -2; s >= step; s -= 2) {
          final ly = bottom - s * space / 2;
          canvas.drawLine(
            Offset(x - space * 0.9, ly),
            Offset(x + space * 0.9, ly),
            ledger,
          );
        }
        if (_spelling[(midi + 12) % 12].$2) {
          _glyph(canvas, _flat, Offset(x - space * 1.7, y), fontSize, c);
        }
        if (n.dynamic == Dynamic.ghost) {
          _glyph(canvas, _parenLeft, Offset(x - space * 1.0, y), fontSize, c);
          _glyph(canvas, _parenRight, Offset(x + space * 0.65, y), fontSize, c);
        }
        _glyph(
          canvas,
          _noteheadBlack,
          Offset(x - space * 0.6 * grow, y),
          fontSize * grow,
          c,
        );
      }
      if (n.dynamic == Dynamic.accent) {
        // Above the staff, or above the note when it is higher.
        final noteY = n.note == tak
            ? bottom - 3.5 * space
            : bottom - _step(scale[n.note].midi) * space / 2;
        final y = noteY - 1.4 * space < bottom - 5 * space
            ? noteY - 1.4 * space
            : bottom - 5 * space;
        _glyph(canvas, _accent, Offset(x - space * 0.55, y), fontSize, c);
      }
      if (n.hand != null) {
        final painter = TextPainter(
          text: TextSpan(
            text: n.hand == Hand.left ? 'L' : 'R',
            style: labelStyle.copyWith(
              color: c.withValues(alpha: 0.8),
              fontSize: space * 1.3,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(
          canvas,
          Offset(x - painter.width / 2, bottom + space * 1.6),
        );
      }
    }

    if (playhead != null) {
      final x = xOf(playhead!.clamp(0, 1));
      canvas.drawLine(
        Offset(x, bottom + space),
        Offset(x, bottom - 5 * space),
        Paint()
          ..color = AppColors.gold
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(_StaffPainter old) => true;
}
