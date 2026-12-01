import 'package:flutter/material.dart';

const kNavy = Color(0xFF1F3A5F);
const kCrimson = Color(0xFFC0392B);
const kTeal = Color(0xFF2A9D8F);

/// Simple dependency-free line chart for one week (14 slots: sabah/akşam x 7 gün).
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.sys,
    required this.dia,
    required this.pulse,
    required this.highSys,
    required this.highDia,
  });

  final List<int?> sys, dia, pulse;
  final int highSys, highDia;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1.45,
          child: CustomPaint(
            painter: _TrendPainter(
              sys: sys,
              dia: dia,
              pulse: pulse,
              highSys: highSys,
              highDia: highDia,
              labelColor: muted,
              gridColor: muted.withAlpha(50),
            ),
            size: Size.infinite,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            _legend(kCrimson, 'Büyük', muted),
            _legend(kNavy, 'Küçük', muted),
            _legend(kTeal, 'Nabız', muted),
          ],
        ),
      ],
    );
  }

  Widget _legend(Color c, String t, Color muted) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(t, style: TextStyle(fontSize: 11, color: muted)),
        ],
      );
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.sys,
    required this.dia,
    required this.pulse,
    required this.highSys,
    required this.highDia,
    required this.labelColor,
    required this.gridColor,
  });

  final List<int?> sys, dia, pulse;
  final int highSys, highDia;
  final Color labelColor, gridColor;

  static const double yMin = 40, yMax = 200;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0, right = 8.0, top = 8.0, bottom = 22.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final n = sys.length;

    double xAt(int i) => left + (n == 1 ? w / 2 : i * w / (n - 1));
    double yAt(num v) => top + h * (1 - (v - yMin) / (yMax - yMin));

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var v = 40; v <= 200; v += 40) {
      canvas.drawLine(Offset(left, yAt(v)), Offset(left + w, yAt(v)), grid);
      _text(canvas, '$v', Offset(left - 4, yAt(v)), right: true);
    }
    for (var i = 0; i < n; i += 2) {
      _text(canvas, '${i ~/ 2 + 1}', Offset(xAt(i) + w / (n - 1) / 2, top + h + 5),
          center: true);
    }

    // Threshold (yüksek) dashed lines.
    _dashed(canvas, Offset(left, yAt(highSys)), Offset(left + w, yAt(highSys)),
        kCrimson.withAlpha(90));
    _dashed(canvas, Offset(left, yAt(highDia)), Offset(left + w, yAt(highDia)),
        kNavy.withAlpha(70));

    void series(List<int?> v, Color c, double width) {
      final line = Paint()
        ..color = c
        ..strokeWidth = width
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final dot = Paint()..color = c;
      Offset? prev;
      for (var i = 0; i < v.length; i++) {
        final val = v[i];
        if (val == null) {
          prev = null;
          continue;
        }
        final p = Offset(xAt(i), yAt(val.clamp(yMin.toInt(), yMax.toInt())));
        if (prev != null) canvas.drawLine(prev, p, line);
        canvas.drawCircle(p, 3.4, dot);
        prev = p;
      }
    }

    series(pulse, kTeal, 1.6);
    series(dia, kNavy, 2.2);
    series(sys, kCrimson, 2.2);
  }

  void _dashed(Canvas c, Offset a, Offset b, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dash = 5.0, gap = 4.0;
    var x = a.dx;
    while (x < b.dx) {
      c.drawLine(Offset(x, a.dy), Offset(x + dash > b.dx ? b.dx : x + dash, a.dy), p);
      x += dash + gap;
    }
  }

  void _text(Canvas canvas, String s, Offset o,
      {bool right = false, bool center = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: 10, color: labelColor)),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = o.dx;
    var dy = o.dy;
    if (right) {
      dx -= tp.width;
      dy -= tp.height / 2;
    } else if (center) {
      dx -= tp.width / 2;
    }
    tp.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) => true;
}
