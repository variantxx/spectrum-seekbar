import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spectrum_seekbar/spectrum_seekbar.dart';

void main() {
  test('style copyWith preserves unspecified values', () {
    const original = SpectrumSeekBarStyle(
      playedColor: Colors.red,
      mirror: false,
      barWidth: 5.0,
    );
    final updated = original.copyWith(barWidth: 7.0);

    expect(updated.playedColor, Colors.red);
    expect(updated.mirror, isFalse);
    expect(updated.barWidth, 7.0);
  });

  test('style remains const-constructible', () {
    const style = SpectrumSeekBarStyle();
    expect(style.barSpacing, 3.0);
  });
}
