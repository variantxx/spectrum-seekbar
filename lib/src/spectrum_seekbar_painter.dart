import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'spectrum_seekbar_style.dart';
import 'spectrum_live_frame.dart';

class SpectrumSeekBarPainter extends CustomPainter {
  SpectrumSeekBarPainter({
    required this.values,
    required this.progress,
    required this.style,
    required ValueListenable<SpectrumSeekBarLiveFrame> liveFrame,
    required this.liveAnimation,
    required this.liveOnly,
    required Listenable repaint,
  }) : _liveFrame = liveFrame,
       super(repaint: repaint);

  final List<double> values;
  final double progress;
  final SpectrumSeekBarStyle style;
  final ValueListenable<SpectrumSeekBarLiveFrame> _liveFrame;
  final Animation<double> liveAnimation;
  final bool liveOnly;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0.0 || size.height <= 0.0) return;

    final frame = _liveFrame.value;
    final liveFrom = frame.from;
    final liveTo = frame.to;
    final width = size.width;
    final height = size.height;
    final centerY = height / 2.0;
    final barWidth = _positiveFinite(style.barWidth, 3.0);
    final gap = _nonNegativeFinite(style.barSpacing);
    final step = math.max(barWidth + gap, 0.1);
    final count = math.max(1, ((width + gap) / step).floor());
    final slotWidth = width / count;
    final actualBarWidth = math.min(barWidth, slotWidth);
    final radius = math.min(
      _nonNegativeFinite(style.barRadius),
      actualBarWidth / 2.0,
    );
    final minHeight = math.min(_nonNegativeFinite(style.minBarHeight), height);
    final rawMax = style.maxBarHeight.isFinite ? style.maxBarHeight : height;
    final maxHeight = math.max(
      minHeight,
      math.min(_nonNegativeFinite(rawMax), height),
    );
    final safeProgress = _clampUnit(progress);
    final blend = _clampUnit(liveAnimation.value);

    if (style.centerLine) {
      final centerPaint = Paint()
        ..color = _withAlpha(style.unplayedColor, 0.25)
        ..strokeWidth = 2;

      canvas.drawLine(
        Offset(0.0, centerY),
        Offset(width, centerY),
        centerPaint,
      );
    }

    final gradient = style.playedGradient;
    final gradientShader = gradient?.createShader(
      Rect.fromLTWH(0.0, 0.0, width, height),
    );

    for (var index = 0; index < count; index++) {
      final x = slotWidth * index + slotWidth / 2.0;
      final position = _clampUnit(x / width);
      final amplitude = liveOnly
          ? _interpolatedLiveSample(liveFrom, liveTo, index, count, blend)
          : _sample(values, index, count);
      final barHeight =
          minHeight + (maxHeight - minHeight) * _clampUnit(amplitude);
      final top = style.mirror ? centerY - barHeight / 2.0 : height - barHeight;
      final rect = Rect.fromLTWH(
        math.max(0.0, x - actualBarWidth / 2.0),
        top.clamp(0.0, height).toDouble(),
        math.min(actualBarWidth, width),
        barHeight.clamp(0.0, height).toDouble(),
      );
      final played = position <= safeProgress;
      final opacity = _clampUnit(
        played ? style.activeOpacity : style.inactiveOpacity,
      );
      final paint = Paint()
        ..color = _withAlpha(
          played ? style.playedColor : style.unplayedColor,
          opacity,
        );

      if (played && gradientShader != null) {
        paint.shader = gradientShader;
      }

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        paint,
      );
    }

    if (style.progressIndicator != ProgressIndicatorStyle.none) {
      final x = width * safeProgress;
      final lineWidth = _positiveFinite(style.progressIndicatorWidth, 1.5);
      final playheadPaint = Paint()
        ..color = style.progressIndicatorColor
        ..strokeWidth = lineWidth;

      canvas.drawLine(Offset(x, 0.0), Offset(x, height), playheadPaint);

      if (style.progressIndicator == ProgressIndicatorStyle.lineAndDot) {
        canvas.drawCircle(
          Offset(x, centerY),
          math.max(2.0, lineWidth),
          Paint()..color = style.progressIndicatorColor,
        );
      }
    }
  }

  double _interpolatedLiveSample(
    List<double> fromValues,
    List<double> toValues,
    int index,
    int count,
    double blend,
  ) {
    final from = _sample(fromValues, index, count);
    final to = _sample(toValues, index, count);

    return from + (to - from) * blend;
  }

  static double _sample(List<double> source, int index, int count) {
    // Empty input intentionally produces zero amplitude.
    //
    // The painter still draws the bar using minBarHeight.
    if (source.isEmpty || count <= 0) {
      return 0.0;
    }

    if (source.length == count) {
      return _clampUnit(source[index]);
    }

    if (count == 1) {
      return _clampUnit(source[source.length ~/ 2]);
    }

    final position = index * (source.length - 1) / (count - 1);
    final left = position.floor();
    final right = math.min(left + 1, source.length - 1);
    final t = position - left;
    final a = _clampUnit(source[left]);
    final b = _clampUnit(source[right]);
    return a + (b - a) * t;
  }

  static double _clampUnit(double value) {
    if (value.isNaN || value <= 0.0) {
      return 0.0;
    }

    if (!value.isFinite || value >= 1.0) {
      return 1.0;
    }

    return value;
  }

  static double _nonNegativeFinite(double value) {
    if (value.isNaN || !value.isFinite || value <= 0.0) {
      return 0.0;
    }

    return value;
  }

  static double _positiveFinite(double value, double fallback) {
    if (value.isNaN || !value.isFinite || value <= 0.0) {
      return fallback;
    }

    return value;
  }

  static Color _withAlpha(Color color, double opacity) {
    return color.withValues(alpha: _clampUnit(opacity));
  }

  @override
  bool shouldRepaint(covariant SpectrumSeekBarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.style != style ||
        oldDelegate.liveOnly != liveOnly ||
        !_listEquals(oldDelegate.values, values);
  }

  static bool _listEquals(List<double> a, List<double> b) {
    if (identical(a, b)) {
      return true;
    }

    if (a.length != b.length) {
      return false;
    }

    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) {
        return false;
      }
    }

    return true;
  }
}
