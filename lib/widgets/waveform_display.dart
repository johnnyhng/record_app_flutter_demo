import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter/foundation.dart'; // Import for debugPrint

class WaveformDisplay extends StatelessWidget {
  final List<double> samples;
  final Color color;
  final double scale;

  const WaveformDisplay({
    Key? key,
    required this.samples,
    this.color = Colors.blue,
    this.scale = 5.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite, // Takes up all available space
      painter: WaveformPainter(
        samples: samples,
        color: color,
        scale: scale,
      ),
    );
  }
}

class WaveformPainter extends CustomPainter {
  final List<double> samples;
  final Color color;
  final double scale;
  late final Paint _paint;

  WaveformPainter({
    required this.samples,
    required this.color,
    required this.scale,
  }) {
    _paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Debug message to ensure data is being passed
    if (kDebugMode) {
      print('Painting waveform with ${samples.length} samples.');
    }

    if (samples.length < 2) return;

    final path = Path();
    final width = size.width;
    final height = size.height;
    final centerY = height / 2;

    // Simple downsampling if there are too many points to draw reasonably
    // This logic is identical to the Kotlin version.
    final step = (samples.length / (width / 4)).ceil();
    final List<double> drawableSamples = [];
    if (step > 1) {
      for (int i = 0; i < samples.length; i += step) {
        drawableSamples.add(samples[i]);
      }
    } else {
      drawableSamples.addAll(samples);
    }

    if (drawableSamples.length < 2) return;

    final points = List<Offset>.generate(drawableSamples.length, (index) {
      final x = index.toDouble() * width / (drawableSamples.length - 1);

      // Clamp the value to be within -centerY and centerY
      final scaledSample = (drawableSamples[index] * centerY * scale)
          .clamp(-centerY, centerY);

      final y = centerY - scaledSample;
      return Offset(x, y);
    });

    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      final midPoint = Offset(
        (points[i].dx + points[i - 1].dx) / 2,
        (points[i].dy + points[i - 1].dy) / 2,
      );
      // This is the Flutter equivalent of path.quadraticBezierTo
      path.quadraticBezierTo(
        points[i - 1].dx,
        points[i - 1].dy,
        midPoint.dx,
        midPoint.dy,
      );
    }
    // Draw the last segment
    path.lineTo(points.last.dx, points.last.dy);

    canvas.drawPath(path, _paint);
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    // Always repaint for real-time effect
    return true;
  }
}