import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Controls the optional playhead drawn over the visualization.
enum ProgressIndicatorStyle {
  /// Do not draw a separate playhead.
  none,

  /// Draw a vertical line at the current progress.
  line,

  /// Draw a vertical line with a small circular marker.
  lineAndDot,
}

/// Visual configuration for [SpectrumSeekBar].
@immutable
class SpectrumSeekBarStyle {
  /// Creates a seekbar style.
  const SpectrumSeekBarStyle({
    this.playedColor = const Color(0xFF8B5CF6),
    this.unplayedColor = const Color(0xFF3A3A42),
    this.playedGradient,
    this.barWidth = 3.0,
    this.barSpacing = 3.0,
    this.minBarHeight = 4.0,
    this.maxBarHeight = double.infinity,
    this.barRadius = 999.0,
    this.mirror = true,
    this.centerLine = false,
    this.progressIndicator = ProgressIndicatorStyle.none,
    this.progressIndicatorWidth = 1.5,
    this.progressIndicatorColor = Colors.white,
    this.inactiveOpacity = 1.0,
    this.activeOpacity = 1.0,
  });

  /// Color for bars at or before the playhead.
  final Color playedColor;

  /// Color for bars after the playhead.
  final Color unplayedColor;

  /// Optional gradient used for played bars.
  final Gradient? playedGradient;

  /// Bar width in logical pixels.
  final double barWidth;

  /// Gap between bars in logical pixels.
  final double barSpacing;

  /// Minimum bar height in logical pixels.
  final double minBarHeight;

  /// Maximum bar height in logical pixels. Infinity means available height.
  final double maxBarHeight;

  /// Corner radius of each bar.
  final double barRadius;

  /// Whether bars extend symmetrically around the vertical center.
  final bool mirror;

  /// Whether to draw a subtle center line behind the bars.
  final bool centerLine;

  /// Optional playhead style.
  final ProgressIndicatorStyle progressIndicator;

  /// Playhead line width in logical pixels.
  final double progressIndicatorWidth;

  /// Playhead color.
  final Color progressIndicatorColor;

  /// Opacity for inactive bars.
  final double inactiveOpacity;

  /// Opacity for active bars.
  final double activeOpacity;

  /// Returns a copy with selected values replaced.
  SpectrumSeekBarStyle copyWith({
    Color? playedColor,
    Color? unplayedColor,
    Gradient? playedGradient,
    double? barWidth,
    double? barSpacing,
    double? minBarHeight,
    double? maxBarHeight,
    double? barRadius,
    bool? mirror,
    bool? centerLine,
    ProgressIndicatorStyle? progressIndicator,
    double? progressIndicatorWidth,
    Color? progressIndicatorColor,
    double? inactiveOpacity,
    double? activeOpacity,
  }) {
    return SpectrumSeekBarStyle(
      playedColor: playedColor ?? this.playedColor,
      unplayedColor: unplayedColor ?? this.unplayedColor,
      playedGradient: playedGradient ?? this.playedGradient,
      barWidth: barWidth ?? this.barWidth,
      barSpacing: barSpacing ?? this.barSpacing,
      minBarHeight: minBarHeight ?? this.minBarHeight,
      maxBarHeight: maxBarHeight ?? this.maxBarHeight,
      barRadius: barRadius ?? this.barRadius,
      mirror: mirror ?? this.mirror,
      centerLine: centerLine ?? this.centerLine,
      progressIndicator: progressIndicator ?? this.progressIndicator,
      progressIndicatorWidth:
          progressIndicatorWidth ?? this.progressIndicatorWidth,
      progressIndicatorColor:
          progressIndicatorColor ?? this.progressIndicatorColor,
      inactiveOpacity: inactiveOpacity ?? this.inactiveOpacity,
      activeOpacity: activeOpacity ?? this.activeOpacity,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SpectrumSeekBarStyle &&
        other.playedColor == playedColor &&
        other.unplayedColor == unplayedColor &&
        other.playedGradient == playedGradient &&
        other.barWidth == barWidth &&
        other.barSpacing == barSpacing &&
        other.minBarHeight == minBarHeight &&
        other.maxBarHeight == maxBarHeight &&
        other.barRadius == barRadius &&
        other.mirror == mirror &&
        other.centerLine == centerLine &&
        other.progressIndicator == progressIndicator &&
        other.progressIndicatorWidth == progressIndicatorWidth &&
        other.progressIndicatorColor == progressIndicatorColor &&
        other.inactiveOpacity == inactiveOpacity &&
        other.activeOpacity == activeOpacity;
  }

  @override
  int get hashCode => Object.hash(
    playedColor,
    unplayedColor,
    playedGradient,
    barWidth,
    barSpacing,
    minBarHeight,
    maxBarHeight,
    barRadius,
    mirror,
    centerLine,
    progressIndicator,
    progressIndicatorWidth,
    progressIndicatorColor,
    inactiveOpacity,
    activeOpacity,
  );
}
