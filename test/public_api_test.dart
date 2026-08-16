import 'package:flutter_test/flutter_test.dart';
import 'package:spectrum_seekbar/spectrum_seekbar.dart';

void main() {
  test('public API types are constructible', () {
    const smoothing = SpectrumSmoothing(attack: 0.8, release: 0.25);
    const style = SpectrumSeekBarStyle();

    expect(smoothing.attack, 0.8);
    expect(style.barWidth, greaterThan(0));
    expect(SpectrumSeekBarMode.waveform, isNotNull);
    expect(
      const SpectrumSmoothing(attack: 0.8, release: 0.25),
      smoothing,
    );
    expect(SpectrumSmoother(smoothing).values, isEmpty);
  });
}
