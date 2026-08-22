import 'package:flutter_test/flutter_test.dart';
import 'package:spectrum_seekbar/spectrum_seekbar.dart';

void main() {
  test('public API types are constructible', () {
    const smoothing = SpectrumSmoothing(attack: 0.8, release: 0.25);
    const style = SpectrumSeekBarStyle();

    expect(smoothing.attack, 0.8);
    expect(style.barWidth, greaterThan(0));
    expect(SpectrumSeekBarMode.waveform, isNotNull);
    expect(const SpectrumSeekDetails(progress: 0.5).progress, 0.5);
    expect(const SpectrumSeekBar.waveform(), isA<SpectrumSeekBar>());
    expect(
      SpectrumSeekBar.live(spectrumStream: const Stream<List<double>>.empty()),
      isA<SpectrumSeekBar>(),
    );
    expect(const SpectrumSmoothing(attack: 0.8, release: 0.25), smoothing);
    expect(SpectrumSmoother(smoothing).values, isEmpty);
  });
}
