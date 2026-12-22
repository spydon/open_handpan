import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../instrument/handpan_scale.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';

enum FieldMark {
  /// The note to play now.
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
    super.key,
  });

  final HandpanScale scale;
  final Map<int, FieldMark> marks;

  /// Notes to play next, in order (scale indices; taks are skipped). Shown
  /// as numbered badges on the fields, joined by arrows.
  final List<int> sequence;

  /// Called with the scale index of a tapped field (simulated input).
  final ValueChanged<int>? onTap;
  final bool showNames;

  @override
  Widget build(BuildContext context) {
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
                duration: const Duration(milliseconds: 250),
                key: ValueKey('$marks $sequence'),
                // A new painter per frame so the animation repaints.
                builder: (context, t, _) => CustomPaint(
                  size: size,
                  painter: _HandpanPainter(
                    scale: scale,
                    marks: marks,
                    sequence: sequence,
                    showNames: showNames,
                    textStyle: painter.textStyle,
                    pulse: t,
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
  });

  final HandpanScale scale;
  final Map<int, FieldMark> marks;
  final List<int> sequence;
  final bool showNames;
  final TextStyle textStyle;

  /// Progress of the mark animation, 0..1.
  final double pulse;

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
    FieldMark.target => AppColors.target,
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

    for (final field in _fields(size)) {
      final mark = marks[field.note.index];
      final markColor = _markColor(mark);
      canvas.save();
      canvas.translate(field.center.dx, field.center.dy);
      canvas.rotate(field.angle);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: field.radiusX * 2,
        height: field.radiusY * 2,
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
            ..color = markColor.withValues(alpha: 0.55 * (1 - 0.4 * pulse))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      // Dimple: lighter rim, darker centre.
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              markColor?.withValues(alpha: 0.9) ?? const Color(0xFF3A434B),
              markColor?.withValues(alpha: 0.6) ?? const Color(0xFF5D6973),
            ],
          ).createShader(rect),
      );
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = markColor ?? const Color(0xFF8A949C),
      );
      canvas.restore();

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
          field.center - Offset(painter.width / 2, painter.height / 2),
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

  /// Opacity of the [step]th note of the sequence: later ones fade.
  double _stepAlpha(int step) => math.max(0.35, 1 - step * 0.2);

  void _paintSequence(Canvas canvas, Size size) {
    final notes = [
      for (final n in sequence)
        if (n >= 0 && n < scale.length) n,
    ];
    if (notes.isEmpty) return;
    final fields = _fields(size);
    final r = size.shortestSide / 2;

    // Arrows from each note to the next.
    for (var i = 0; i + 1 < notes.length; i++) {
      final from = fields[notes[i]], to = fields[notes[i + 1]];
      if (from == to) continue;
      _paintArrow(
        canvas,
        from,
        to,
        r,
        AppColors.target.withValues(alpha: 0.9 * _stepAlpha(i + 1)),
      );
    }

    // Badges with the step numbers; a field played more than once gets all
    // of its numbers (e.g. "1·3").
    final steps = <int, List<int>>{};
    for (final (i, n) in notes.indexed) {
      steps.putIfAbsent(n, () => []).add(i);
    }
    for (final MapEntry(key: note, value: indices) in steps.entries) {
      final field = fields[note];
      final first = indices.first;
      final label = indices.map((i) => '${i + 1}').join('·');
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: textStyle.copyWith(
            color: first == 0 ? AppColors.night : Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: r * 0.09,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final height = r * 0.13;
      final badge = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: field.center,
          width: math.max(height, text.width + height * 0.5),
          height: height,
        ),
        Radius.circular(height / 2),
      );
      final alpha = _stepAlpha(first);
      canvas.drawRRect(
        badge,
        Paint()
          ..color = (first == 0 ? Colors.white : AppColors.deepSea).withValues(
            alpha: 0.95 * alpha,
          ),
      );
      canvas.drawRRect(
        badge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.target.withValues(alpha: alpha),
      );
      canvas.saveLayer(
        badge.outerRect.inflate(2),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
      text.paint(
        canvas,
        field.center - Offset(text.width / 2, text.height / 2),
      );
      canvas.restore();
    }
  }

  void _paintArrow(Canvas canvas, _Field from, _Field to, double r, Color c) {
    final delta = to.center - from.center;
    final distance = delta.distance;
    final direction = delta / distance;
    // Start and end at the edge of the badges, so they stay readable.
    final gap = r * 0.1;
    if (distance < gap * 2.5) return;
    final start = from.center + direction * gap;
    final end = to.center - direction * gap;
    // Bend slightly, so arrows between the same fields in both directions
    // don't overlap.
    final normal = Offset(-direction.dy, direction.dx);
    final control = (start + end) / 2 + normal * distance * 0.12;
    final paint = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy),
      paint,
    );
    // Arrowhead along the curve's direction at its end.
    final tangent = end - control;
    final t = tangent / tangent.distance;
    final head = r * 0.055;
    final side = Offset(-t.dy, t.dx);
    canvas.drawPath(
      Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(
          end.dx - t.dx * head + side.dx * head * 0.6,
          end.dy - t.dy * head + side.dy * head * 0.6,
        )
        ..lineTo(
          end.dx - t.dx * head - side.dx * head * 0.6,
          end.dy - t.dy * head - side.dy * head * 0.6,
        )
        ..close(),
      Paint()..color = c,
    );
  }

  @override
  bool shouldRepaint(_HandpanPainter old) =>
      old.scale != scale ||
      !listEquals(old.sequence, sequence) ||
      !mapEquals(old.marks, marks) ||
      old.pulse != pulse ||
      old.showNames != showNames ||
      old.textStyle != textStyle;
}
