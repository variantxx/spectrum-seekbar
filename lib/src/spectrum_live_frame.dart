import 'package:flutter/foundation.dart';

@immutable
class SpectrumSeekBarLiveFrame {
  const SpectrumSeekBarLiveFrame({
    this.from = const <double>[],
    this.to = const <double>[],
  });

  final List<double> from;
  final List<double> to;
}
