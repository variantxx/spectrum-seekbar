import 'package:flutter/foundation.dart';

/// Attack/release parameters for live spectrum smoothing.
@immutable
class SpectrumSmoothing {
  /// Creates smoothing parameters.
  const SpectrumSmoothing({
    this.attack = 0.75,
    this.release = 0.35,
  });

  /// Responsiveness when an amplitude rises.
  final double attack;

  /// Responsiveness when an amplitude falls.
  final double release;

  @override
  bool operator ==(Object other) {
    return other is SpectrumSmoothing &&
        other.attack == attack &&
        other.release == release;
  }

  @override
  int get hashCode => Object.hash(attack, release);
}

/// Applies attack/release smoothing to incoming spectrum frames.
class SpectrumSmoother {
  /// Creates a smoother using [smoothing].
  SpectrumSmoother(this.smoothing);

  /// Configured smoothing parameters.
  final SpectrumSmoothing smoothing;

  List<double> _values = const <double>[];

  /// The current smoothed frame.
  List<double> get values => List<double>.unmodifiable(_values);

  /// Updates the smoother with a new frame.
  List<double> update(List<double> next) {
    if (next.isEmpty) {
      _values = const <double>[];
      return _values;
    }

    if (_values.length != next.length) {
      _values = List<double>.generate(
        next.length,
        (index) => _clampUnit(next[index]),
        growable: false,
      );
      return _values;
    }

    final output = List<double>.filled(next.length, 0.0, growable: false);
    final attack = _factor(smoothing.attack);
    final release = _factor(smoothing.release);

    for (var index = 0; index < next.length; index++) {
      final target = _clampUnit(next[index]);
      final current = _values[index];
      final factor = target >= current ? attack : release;
      output[index] = current + (target - current) * factor;
    }

    _values = output;
    return _values;
  }

  /// Clears accumulated smoothing state.
  void reset() {
    _values = const <double>[];
  }

  static double _factor(double value) {
    if (value.isNaN || value <= 0.0 || !value.isFinite) return 0.0;
    return value >= 1.0 ? 1.0 : value;
  }

  static double _clampUnit(double value) {
    if (value.isNaN || value <= 0.0) return 0.0;
    if (!value.isFinite || value >= 1.0) return 1.0;
    return value;
  }
}
