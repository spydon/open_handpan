import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../instrument/handpan_scale.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import 'motion.dart';
import 'tab_view.dart' show noteColor, noteLabel;

enum FieldMark {
  /// The note to play now; pulsates in size and colour.
  target,

  /// A note coming up next (dimmer than target).
  upcoming,
  correct,
  wrong,

  /// Probably heard instead of the target, but not counted as a mistake.
  unsure,

  /// The note that was just heard (neutral, e.g. tuner/calibration).
  heard,
}

/// Top-down drawing of a handpan with the ding in the centre and the tone
/// fields around it. Fields can be marked and optionally tapped.
class HandpanDiagram extends StatelessWidget {
  const HandpanDiagram({
    required this.scale,
    this.marks = const {},
    this.onTap,
    this.showNames = false,
    this.sequence = const [],
    this.sequenceKey,
    super.key,
  });

  final HandpanScale scale;
  final Map<int, FieldMark> marks;

  /// Notes to play next, in order (scale indices; taks are skipped), joined
  /// by arrows that fade towards the later ones.
  final List<int> sequence;

  /// The arrows are drawn one after another, quickly, whenever this changes
  /// (e.g. at the start of each exercise), to show the way through.
  final Object? sequenceKey;

  /// Called with the scale index of a tapped field (simulated input).
  final ValueChanged<int>? onTap;
  final bool showNames;

  @override
  Widget build(BuildContext context) {
    final targets = [
      for (final MapEntry(:key, :value) in marks.entries)
        if (value == FieldMark.target) key,
    ];
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final painter = _HandpanPainter(
            scale: scale,
            marks: marks,
            sequence: sequence,
            showNames: showNames,
            textStyle: Theme.of(context).textTheme.labelSmall!,
          );
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: onTap == null
                ? null
                : (details) {
                    final note = painter.noteAt(size, details.localPosition);
                    if (note != null) onTap!(note);
                  },
            child: Semantics(
              label: AppLocalizations.of(context).handpanDiagram,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                // About a quarter of a second per arrow.
                duration: Duration(
                  milliseconds: 250 * math.max(1, sequence.length - 1),
                ),
                key: ValueKey(('reveal', sequenceKey)),
                builder: (context, reveal, _) => TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 250),
                  key: ValueKey('$marks $sequence'),
                  // A new painter per frame so the animation repaints.
                  builder: (context, t, _) => Pulsating(
                    active: targets.isNotEmpty,
                    trigger: targets.join(','),
                    builder: (context, targetPulse) => CustomPaint(
                      size: size,
                      painter: _HandpanPainter(
                        scale: scale,
                        marks: marks,
                        sequence: sequence,
                        showNames: showNames,
                        textStyle: painter.textStyle,
                        pulse: t,
                        targetPulse: targetPulse,
                        reveal: reveal,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Field {
  const _Field(this.note, this.center, this.radiusX, this.radiusY, this.angle);

  final HandpanNote note;
  final Offset center;
  final double radiusX;
  final double radiusY;

  /// Rotation in radians.
  final double angle;

  bool contains(Offset p) {
    final d = p - center;
    final cos = math.cos(-angle), sin = math.sin(-angle);
    final x = d.dx * cos - d.dy * sin;
    final y = d.dx * sin + d.dy * cos;
    return (x * x) / (radiusX * radiusX) + (y * y) / (radiusY * radiusY) <= 1.2;
  }
}

class _HandpanPainter extends CustomPainter {
  _HandpanPainter({
    required this.scale,
    required this.marks,
    required this.showNames,
    required this.textStyle,
    this.sequence = const [],
    this.pulse = 1,
    this.targetPulse = 0,
    this.reveal = 1,
  });

  final HandpanScale scale;
  final Map<int, FieldMark> marks;
  final List<int> sequence;
  final bool showNames;
  final TextStyle textStyle;

  /// Progress of the mark animation, 0..1.
  final double pulse;

  /// How far the target is into its pulse, 0 (normal) to 1 (largest and
  /// brightest).
  final double targetPulse;

  /// How much of the [sequence] arrows is drawn, 0..1.
  final double reveal;

  List<_Field> _fields(Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final low = scale.notes.skip(1).map((n) => n.midi).reduce(math.min);
    final high = scale.notes.skip(1).map((n) => n.midi).reduce(math.max);
    return [
      for (final note in scale.notes)
        if (note.isDing)
          _Field(note, center, r * 0.22, r * 0.22, 0)
        else
          () {
            final a = note.angle * math.pi / 180;
            final c =
                center + Offset(math.sin(a), -math.cos(a)) * note.radius * r;
            // Lower notes are bigger.
            final t = high == low ? 0.5 : (note.midi - low) / (high - low);
            final size = r * (0.2 - 0.07 * t);
            return _Field(note, c, size * 0.8, size, a);
          }(),
    ];
  }

  int? noteAt(Size size, Offset position) {
    for (final field in _fields(size)) {
      if (field.contains(position)) return field.note.index;
    }
    return null;
  }

  Color? _markColor(FieldMark? mark) => switch (mark) {
    FieldMark.target => Color.lerp(
      AppColors.target,
      AppColors.targetBright,
      targetPulse,
    ),
    FieldMark.upcoming => AppColors.target.withValues(alpha: 0.35),
    FieldMark.correct => AppColors.correct,
    FieldMark.wrong => AppColors.wrong,
    FieldMark.unsure => AppColors.unsure,
    FieldMark.heard => AppColors.gold,
    null => null,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;

    // Shell with a soft metallic gradient and shadow.
    canvas.drawCircle(
      center + Offset(0, r * 0.03),
      r * 0.98,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawCircle(
      center,
      r * 0.97,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 1.1,
          colors: const [Color(0xFF6E7A84), AppColors.steel, Color(0xFF2E363D)],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r * 0.97,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.02
        ..color = const Color(0xFF8A949C),
    );

    bool isTarget(_Field f) => marks[f.note.index] == FieldMark.target;
    final fields = _fields(size);
    // Targets last, so they grow over their neighbours.
    for (final field in [
      ...fields.where((f) => !isTarget(f)),
      ...fields.where(isTarget),
    ]) {
      final target = isTarget(field);
      final markColor = _markColor(marks[field.note.index]);
      final fieldScale = target ? 1 + 0.25 * targetPulse : 1.0;
      canvas.save();
      canvas.translate(field.center.dx, field.center.dy);
      canvas.rotate(field.angle);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: field.radiusX * 2 * fieldScale,
        height: field.radiusY * 2 * fieldScale,
      );
      if (markColor != null) {
        final grow = 1 + 0.25 * pulse;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: rect.width * grow,
            height: rect.height * grow,
          ),
          Paint()
            ..color = markColor.withValues(
              alpha: 0.55 * (1 - 0.4 * pulse) * markColor.a,
            )
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      // Dimple: lighter rim, darker centre.
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              markColor?.withValues(alpha: 0.9 * markColor.a) ??
                  const Color(0xFF3A434B),
              markColor?.withValues(alpha: 0.6 * markColor.a) ??
                  const Color(0xFF5D6973),
            ],
          ).createShader(rect),
      );
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = target ? 3 : 1.5
          ..color = markColor ?? const Color(0xFF8A949C),
      );
      canvas.restore();

      // The field number (D for the ding) in the note's colour, as in tab
      // notation.
      final label = r * 0.075 * fieldScale;
      canvas.drawCircle(
        field.center,
        label,
        Paint()..color = noteColor(field.note.index),
      );
      final number = TextPainter(
        text: TextSpan(
          text: noteLabel(field.note.index),
          style: textStyle.copyWith(
            color: AppColors.night,
            fontSize: label * 1.15,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      number.paint(
        canvas,
        field.center - Offset(number.width / 2, number.height / 2),
      );
      if (showNames) {
        final painter = TextPainter(
          text: TextSpan(
            text: field.note.name,
            style: textStyle.copyWith(color: Colors.white70),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(
          canvas,
          field.center + Offset(-painter.width / 2, label * 1.3),
        );
      }
    }

    _paintSequence(canvas, size);

    // A small marker where the player sits.
    final player = center + Offset(0, r * 1.0);
    canvas.drawCircle(
      player,
      r * 0.025,
      Paint()..color = AppColors.sage.withValues(alpha: 0.8),
    );
  }

  /// Opacity of the [step]th arrow of the sequence: later ones fade.
  double _stepAlpha(int step) => math.max(0.4, 1 - step * 0.2);

  void _paintSequence(Canvas canvas, Size size) {
    final notes = [
      for (final n in sequence)
        if (n >= 0 && n < scale.length) n,
    ];
    if (notes.length < 2) return;
    final fields = _fields(size);
    final r = size.shortestSide / 2;

    // Arrows from each note to the next, drawn one after another while
    // [reveal] runs from 0 to 1.
    final arrows = notes.length - 1;
    final shown = reveal * arrows;
    // Later arrows first, so the next one to play is on top.
    for (var i = arrows - 1; i >= 0; i--) {
      final progress = (shown - i).clamp(0.0, 1.0);
      if (progress == 0) continue;
      final from = fields[notes[i]], to = fields[notes[i + 1]];
      if (from == to) continue;
      _paintArrow(canvas, from, to, fields, r, _stepAlpha(i), progress);
    }
  }

  void _paintArrow(
    Canvas canvas,
    _Field from,
    _Field to,
    List<_Field> fields,
    double r,
    double alpha,
    double progress,
  ) {
    final delta = to.center - from.center;
    final distance = delta.distance;
    final direction = delta / distance;
    // Start and end at the edge of the number labels, so they stay
    // readable.
    final gap = r * 0.1;
    if (distance < gap * 2.5) return;
    final start = from.center + direction * gap;
    final end = to.center - direction * (gap + r * 0.01);
    // Bend slightly, so arrows between the same fields in both directions
    // don't overlap, and further to go around fields in the way.
    final normal = Offset(-direction.dy, direction.dx);
    Offset controlFor(double bend) =>
        (start + end) / 2 + normal * distance * bend;
    bool clear(Offset control) {
      for (final field in fields) {
        if (field == from || field == to) continue;
        for (var k = 1; k < 20; k++) {
          final t = k / 20;
          final point =
              start * ((1 - t) * (1 - t)) +
              control * (2 * (1 - t) * t) +
              end * (t * t);
          if ((point - field.center).distance < r * 0.13) return false;
        }
      }
      return true;
    }

    final control = [
      0.12,
      0.3,
      -0.3,
      0.5,
      -0.5,
    ].map(controlFor).firstWhere(clear, orElse: () => controlFor(0.12));
    final curve = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    final metric = curve.computeMetrics().first;
    final length = metric.length * progress;
    final head = r * 0.085;
    final tip = metric.getTangentForOffset(length)!;
    // The line stops where the arrowhead starts, so the tip stays sharp.
    final line = metric.extractPath(0, math.max(0, length - head * 0.6));
    final color = AppColors.target.withValues(alpha: alpha);
    final outline = AppColors.night.withValues(alpha: 0.55 * alpha);

    // A dark outline keeps the arrow visible on the light and dark parts of
    // the shell.
    canvas.drawPath(
      line,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..strokeCap = StrokeCap.round,
    );
    final t = tip.vector;
    final side = Offset(-t.dy, t.dx);
    final p = tip.position;
    final arrowhead = Path()
      ..moveTo(p.dx, p.dy)
      ..lineTo(
        p.dx - t.dx * head + side.dx * head * 0.62,
        p.dy - t.dy * head + side.dy * head * 0.62,
      )
      ..lineTo(p.dx - t.dx * head * 0.7, p.dy - t.dy * head * 0.7)
      ..lineTo(
        p.dx - t.dx * head - side.dx * head * 0.62,
        p.dy - t.dy * head - side.dy * head * 0.62,
      )
      ..close();
    canvas.drawPath(
      arrowhead,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.025
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.03
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(arrowhead, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HandpanPainter old) =>
      old.scale != scale ||
      !listEquals(old.sequence, sequence) ||
      !mapEquals(old.marks, marks) ||
      old.pulse != pulse ||
      old.targetPulse != targetPulse ||
      old.reveal != reveal ||
      old.showNames != showNames ||
      old.textStyle != textStyle;
}
