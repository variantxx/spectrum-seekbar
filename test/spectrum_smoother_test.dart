import 'package:flutter_test/flutter_test.dart';
import 'package:spectrum_seekbar/spectrum_seekbar.dart';

void main() {
  test('smooths rising values with attack', () {
    final smoother = SpectrumSmoother(
      const SpectrumSmoothing(attack: 0.5, release: 0.5),
    );

    expect(smoother.update(<double>[0.0, 0.0]), <double>[0.0, 0.0]);
    expect(smoother.update(<double>[1.0, 1.0]), <double>[0.5, 0.5]);
  });

  test('normalizes out-of-range values', () {
    final smoother = SpectrumSmoother(const SpectrumSmoothing());
    expect(
      smoother.update(<double>[2.0, -1.0]),
      <double>[1.0, 0.0],
    );
  });

  test('empty frames reset state', () {
    final smoother = SpectrumSmoother(const SpectrumSmoothing());
    smoother.update(<double>[0.5, 0.5]);
    expect(smoother.update(const <double>[]), isEmpty);
  });
}
