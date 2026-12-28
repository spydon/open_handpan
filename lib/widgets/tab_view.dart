import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../curriculum/models.dart';
import '../theme.dart';
import 'motion.dart';

/// Colour of a note in tab notation and on the handpan diagram: gold for the
/// ding, a distinct pastel per tone field.
Color noteColor(int note) => switch (note) {
  tak => AppColors.sage,
  0 => AppColors.gold,
  _ => _fieldColors[(note - 1) % _fieldColors.length],
};

const _fieldColors = [
  Color(0xFFE98A8A), // 1 coral
  Color(0xFFF2A66E), // 2 orange
  Color(0xFFEF8DB8), // 3 pink
  Color(0xFF8FD18A), // 4 green
  Color(0xFFC39BEA), // 5 purple
  Color(0xFF7EC8E3), // 6 sky
  Color(0xFFA3AAF2), // 7 periwinkle
  Color(0xFF6FD3C1), // 8 teal
  Color(0xFFC2D86A), // 9 lime
];

/// How a note is written in tab notation: D for the ding, T for a tak, the
/// field number otherwise.
String noteLabel(int note) => switch (note) {
  tak => 'T',
  0 => 'D',
  _ => '$note',
};

enum TabNoteState { normal, active, correct, wrong, hidden }

class TabNote {
  const TabNote({
    required this.note,
    required this.x,
    this.state = TabNoteState.normal,
    this.dynamic = Dynamic.normal,
    this.hand,
  });

  /// Scale index or [tak].
  final int note;

  /// Horizontal position of the note's centre, 0..1.
  final double x;
  final TabNoteState state;
  final Dynamic dynamic;
  final Hand? hand;

  @override
  bool operator ==(Object other) =>
      other is TabNote &&
      other.note == note &&
      other.x == x &&
      other.state == state &&
      other.dynamic == dynamic &&
      other.hand == hand;

  @override
  int get hashCode => Object.hash(note, x, state, dynamic, hand);
}

/// A bar of a rhythm, for the count line above the notes.
class TabMeasure {
  const TabMeasure({
    required this.number,
    required this.start,
    required this.end,
    required this.counts,
  });

  /// Shown in a small box at the start of the bar, 1-based.
  final int number;

  /// Horizontal extent, 0..1.
  final double start;
  final double end;

  /// Count labels and their positions (0..1), e.g. "1", "+", "2", ...
  final List<(String, double)> counts;

  @override
  bool operator ==(Object other) =>
      other is TabMeasure &&
      other.number == number &&
      other.start == start &&
      other.end == end &&
      listEquals(other.counts, counts);

  @override
  int get hashCode => Object.hash(number, start, end, Object.hashAll(counts));
}

/// Handpan tab notation: each note is a coloured circle with its field
/// number (D for the ding, a dashed T for a tak). Notes struck at the same
/// time are stacked. Rhythms get bars with a count line ("1 + 2 + ...").
class TabView extends StatelessWidget {
  const TabView({
    required this.notes,
    this.bars = const [],
    this.playhead,
    this.maxNoteSize = 34,
    super.key,
  });

  final List<TabNote> notes;
  final List<TabMeasure> bars;

  /// Optional playhead position, 0..1.
  final double? playhead;

  /// Largest circle diameter; smaller when notes are close together.
  final double maxNoteSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = notes.indexWhere((n) => n.state == TabNoteState.active);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final size = _noteSize(width);
        final lanes = _lanes();
        final countHeight = bars.isEmpty ? 0.0 : size * 1.25;
        final height = countHeight + size * (1.55 * lanes + 0.75);
        return SizedBox(
          width: width,
          height: height,
          child: Pulsating(
            active: active >= 0,
            trigger: active,
            builder: (context, pulse) => CustomPaint(
              size: Size(width, height),
              painter: _TabPainter(
                notes: notes,
                bars: bars,
                playhead: playhead,
                noteSize: size,
                countHeight: countHeight,
                color: theme.colorScheme.onSurface,
                textStyle: theme.textTheme.labelLarge ?? const TextStyle(),
                pulse: pulse,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Circles shrink so neighbouring notes never overlap.
  double _noteSize(double width) {
    final xs = {for (final n in notes) n.x}.toList()..sort();
    var gap = 1.0;
    for (var i = 1; i < xs.length; i++) {
      gap = math.min(gap, xs[i] - xs[i - 1]);
    }
    // Rhythms leave room for every eighth note, even when there is none.
    for (final bar in bars) {
      if (bar.counts.length > 1) {
        gap = math.min(gap, (bar.end - bar.start) / bar.counts.length);
      }
    }
    return (gap * width * 0.75).clamp(14.0, maxNoteSize);
  }

  int _lanes() {
    final perX = <double, int>{};
    for (final n in notes) {
      perX[n.x] = (perX[n.x] ?? 0) + 1;
    }
    return perX.values.fold(1, math.max);
  }
}

class _TabPainter extends CustomPainter {
  _TabPainter({
    required this.notes,
    required this.bars,
    required this.playhead,
    required this.noteSize,
    required this.countHeight,
    required this.color,
    required this.textStyle,
    required this.pulse,
  });

  final List<TabNote> notes;
  final List<TabMeasure> bars;
  final double? playhead;
  final double noteSize;
  final double countHeight;
  final Color color;
  final TextStyle textStyle;

  /// How far the active note is into its pulse, 0..1.
  final double pulse;

  void _text(
    Canvas canvas,
    String text,
    Offset center,
    double size,
    Color c, {
    FontWeight weight = FontWeight.w700,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: textStyle.copyWith(
          color: c,
          fontSize: size,
          fontWeight: weight,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = noteSize / 2;
    // Keep circles at the edges inside the view.
    final left = r + 2;
    final width = size.width - 2 * left;
    double xOf(double x) => left + x * width;
    final line = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    for (final bar in bars) {
      final x = xOf(bar.start) - r * 0.9;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      // Bar number in a small box.
      final box = Rect.fromLTWH(x + 3, 1, r * 0.9, r * 0.9);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = color.withValues(alpha: 0.5),
      );
      _text(
        canvas,
        '${bar.number}',
        box.center,
        r * 0.65,
        color.withValues(alpha: 0.8),
      );
      for (final (label, at) in bar.counts) {
        _text(
          canvas,
          label,
          Offset(xOf(at), countHeight * 0.72),
          r * (label == '+' ? 0.7 : 0.75),
          color.withValues(alpha: label == '+' ? 0.5 : 0.8),
          weight: FontWeight.w600,
        );
      }
    }

    // Stack notes struck at the same time.
    final lane = <double, int>{};
    for (final n in notes) {
      final index = lane[n.x] ?? 0;
      lane[n.x] = index + 1;
      final center = Offset(
        xOf(n.x),
        countHeight + r * 1.1 + index * noteSize * 1.55,
      );
      _paintNote(canvas, n, center, r);
    }

    if (playhead case final p?) {
      final x = xOf(p.clamp(0, 1));
      canvas.drawLine(
        Offset(x, countHeight),
        Offset(x, size.height),
        Paint()
          ..color = AppColors.gold
          ..strokeWidth = 2.5,
      );
    }
  }

  void _paintNote(Canvas canvas, TabNote n, Offset center, double r) {
    final ghost = n.dynamic == Dynamic.ghost;
    final active = n.state == TabNoteState.active;
    final radius = (ghost ? r * 0.75 : r) * (active ? 1 + 0.2 * pulse : 1);
    // Towards the text colour, which stands out in both themes.
    final activeColor = Color.lerp(AppColors.target, color, 0.7 * pulse)!;
    if (n.state == TabNoteState.hidden) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color.withValues(alpha: 0.3),
      );
      _text(canvas, '?', center, radius, color.withValues(alpha: 0.4));
      return;
    }
    final fill = noteColor(n.note);
    if (active) {
      canvas.drawCircle(
        center,
        radius * 1.35,
        Paint()
          ..color = AppColors.target.withValues(alpha: 0.4 + 0.4 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    if (n.note == tak) {
      _dashedCircle(canvas, center, radius, color.withValues(alpha: 0.8));
      _text(canvas, 'T', center, radius, color);
    } else {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = ghost ? fill.withValues(alpha: fill.a * 0.6) : fill,
      );
      _text(canvas, noteLabel(n.note), center, radius * 1.05, AppColors.night);
    }
    final ring = switch (n.state) {
      TabNoteState.active => activeColor,
      TabNoteState.correct => AppColors.correct,
      TabNoteState.wrong => AppColors.wrong,
      _ => null,
    };
    if (ring != null) {
      canvas.drawCircle(
        center,
        radius + 2.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = ring,
      );
    }
    if (n.dynamic == Dynamic.accent) {
      // An accent mark (>) above the note.
      final y = center.dy - radius - r * 0.45;
      final w = r * 0.45, h = r * 0.22;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx - w, y - h)
          ..lineTo(center.dx + w, y)
          ..lineTo(center.dx - w, y + h),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
    if (n.hand case final hand?) {
      // Right hand: a filled bar, left hand: an outlined one, with a letter.
      final bar = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + Offset(0, r + r * 0.4),
          width: r * 1.3,
          height: r * 0.32,
        ),
        Radius.circular(r * 0.16),
      );
      final handColor = hand == Hand.right
          ? const Color(0xFFB07A3B)
          : AppColors.target;
      canvas.drawRRect(
        bar,
        hand == Hand.right
            ? (Paint()..color = handColor)
            : (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.5
                ..color = handColor),
      );
      _text(
        canvas,
        hand == Hand.left ? 'L' : 'R',
        center + Offset(0, r + r * 1.0),
        r * 0.55,
        handColor,
      );
    }
  }

  void _dashedCircle(Canvas canvas, Offset center, double radius, Color c) {
    const dashes = 12;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = c;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        rect,
        i * 2 * math.pi / dashes,
        math.pi / dashes,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TabPainter old) =>
      !listEquals(old.notes, notes) ||
      !listEquals(old.bars, bars) ||
      old.playhead != playhead ||
      old.noteSize != noteSize ||
      old.countHeight != countHeight ||
      old.color != color ||
      old.textStyle != textStyle ||
      old.pulse != pulse;
}
