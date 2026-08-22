import 'dart:async';

import 'package:flutter/material.dart';

import 'spectrum_seekbar_painter.dart';
import 'spectrum_seekbar_style.dart';
import 'spectrum_smoother.dart';
import 'spectrum_live_frame.dart';

/// Controls how the input data is visualized.
enum SpectrumSeekBarMode { waveform, liveSpectrum }

/// Called when the seekbar reports a seek interaction.
typedef SpectrumSeekCallback = void Function(SpectrumSeekDetails details);

/// Details for a seek interaction.
@immutable
class SpectrumSeekDetails {
  /// Creates seek details from normalized [progress] and optional [duration].
  const SpectrumSeekDetails({
    required this.progress,
    this.position,
    this.duration,
  });

  /// Normalized seek progress from 0 to 1.
  final double progress;

  /// Seek position calculated from [progress] and [duration], when available.
  final Duration? position;

  /// Total media duration supplied to the seekbar, when available.
  final Duration? duration;
}

class SpectrumSeekBar extends StatefulWidget {
  /// Creates a spectrum seekbar.
  const SpectrumSeekBar({
    super.key,
    this.values = const <double>[],
    this.progress = 0.0,
    this.position,
    this.duration,
    this.spectrumStream,
    this.mode = SpectrumSeekBarMode.waveform,
    this.isPlaying = true,
    this.smoothing = const SpectrumSmoothing(),
    this.animationDuration = const Duration(milliseconds: 16),
    this.animationCurve = Curves.easeOut,
    this.style = const SpectrumSeekBarStyle(),
    this.height = 48.0,
    this.onChangeStart,
    this.onChanged,
    this.onChangeEnd,
    this.onSeekStart,
    this.onSeekUpdate,
    this.onSeekEnd,
    this.onSeek,
    this.semanticsLabel = 'Audio progress',
    this.onTap,
    this.enabled = true,
  });

  /// Creates a seekbar configured for precomputed waveform data.
  const SpectrumSeekBar.waveform({
    super.key,
    this.values = const <double>[],
    this.progress = 0.0,
    this.position,
    this.duration,
    this.isPlaying = true,
    this.smoothing = const SpectrumSmoothing(),
    this.animationDuration = const Duration(milliseconds: 16),
    this.animationCurve = Curves.easeOut,
    this.style = const SpectrumSeekBarStyle(),
    this.height = 48.0,
    this.onChangeStart,
    this.onChanged,
    this.onChangeEnd,
    this.onSeekStart,
    this.onSeekUpdate,
    this.onSeekEnd,
    this.onSeek,
    this.semanticsLabel = 'Audio progress',
    this.onTap,
    this.enabled = true,
  }) : spectrumStream = null,
       mode = SpectrumSeekBarMode.waveform;

  /// Creates a seekbar configured for live spectrum frames.
  const SpectrumSeekBar.live({
    super.key,
    required this.spectrumStream,
    this.progress = 0.0,
    this.position,
    this.duration,
    this.isPlaying = true,
    this.smoothing = const SpectrumSmoothing(),
    this.animationDuration = const Duration(milliseconds: 16),
    this.animationCurve = Curves.easeOut,
    this.style = const SpectrumSeekBarStyle(),
    this.height = 48.0,
    this.onChangeStart,
    this.onChanged,
    this.onChangeEnd,
    this.onSeekStart,
    this.onSeekUpdate,
    this.onSeekEnd,
    this.onSeek,
    this.semanticsLabel = 'Audio progress',
    this.onTap,
    this.enabled = true,
  }) : values = const <double>[],
       mode = SpectrumSeekBarMode.liveSpectrum;

  /// Precomputed normalized waveform/amplitude samples.
  final List<double> values;

  /// Normalized playback progress from 0 to 1.
  final double progress;

  /// Optional authoritative playback position.
  final Duration? position;

  /// Optional authoritative playback duration.
  final Duration? duration;

  /// Optional stream of current audio-analysis frames.
  final Stream<List<double>>? spectrumStream;

  /// Visualization mode.
  final SpectrumSeekBarMode mode;

  /// Whether the host reports active playback.
  final bool isPlaying;

  /// Attack/release smoothing for incoming live frames.
  final SpectrumSmoothing smoothing;

  /// Interpolation time between two supplied live frames.
  final Duration animationDuration;

  /// Curve applied to live-frame interpolation.
  final Curve animationCurve;

  /// Visual styling.
  final SpectrumSeekBarStyle style;

  /// Desired height in logical pixels.
  final double height;

  /// Called when pointer seeking starts.
  final ValueChanged<double>? onChangeStart;

  /// Called during pointer seeking.
  final ValueChanged<double>? onChanged;

  /// Called when pointer seeking ends.
  final ValueChanged<double>? onChangeEnd;

  /// Called with richer seek details when pointer or semantic seeking starts.
  final SpectrumSeekCallback? onSeekStart;

  /// Called with richer seek details while pointer or semantic seeking updates.
  final SpectrumSeekCallback? onSeekUpdate;

  /// Called with richer seek details when pointer or semantic seeking ends.
  final SpectrumSeekCallback? onSeekEnd;

  /// Called with richer seek details when a seek interaction commits.
  final SpectrumSeekCallback? onSeek;

  /// Semantic label exposed to assistive technologies.
  final String semanticsLabel;

  /// Called for tap-to-seek after the value is calculated.
  final ValueChanged<double>? onTap;

  /// Enables pointer and accessibility seeking.
  final bool enabled;

  /// The normalized position currently supplied by the host.
  double get effectiveProgress {
    final durationValue = duration;
    if (position != null &&
        durationValue != null &&
        durationValue.inMicroseconds > 0) {
      return _clampUnit(
        position!.inMicroseconds / durationValue.inMicroseconds,
      );
    }
    return _clampUnit(progress);
  }

  static double _clampUnit(double value) {
    if (value.isNaN || value <= 0.0) return 0.0;
    if (!value.isFinite || value >= 1.0) return 1.0;
    return value;
  }

  @override
  State<SpectrumSeekBar> createState() => _SpectrumSeekBarState();
}

class _SpectrumSeekBarState extends State<SpectrumSeekBar>
    with SingleTickerProviderStateMixin {
  StreamSubscription<List<double>>? _subscription;
  late SpectrumSmoother _smoother;
  late AnimationController _animationController;
  late CurvedAnimation _frameBlend;
  late ValueNotifier<SpectrumSeekBarLiveFrame> _liveFrame;
  late Listenable _liveRepaint;
  bool _dragging = false;
  double _dragProgress = 0.0;

  double get _visualProgress =>
      _dragging ? _dragProgress : widget.effectiveProgress;

  @override
  void initState() {
    super.initState();
    _smoother = SpectrumSmoother(widget.smoothing);
    _animationController = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.animationDuration),
    );
    _frameBlend = CurvedAnimation(
      parent: _animationController,
      curve: widget.animationCurve,
    );
    _liveFrame = ValueNotifier(const SpectrumSeekBarLiveFrame());
    _liveRepaint = Listenable.merge([_liveFrame, _animationController]);
    _dragProgress = widget.effectiveProgress;
    _subscribe();
  }

  Duration _safeDuration(Duration duration) {
    return duration > Duration.zero
        ? duration
        : const Duration(milliseconds: 1);
  }

  void _replaceAnimationCurve(Curve curve) {
    _frameBlend.dispose();
    _frameBlend = CurvedAnimation(parent: _animationController, curve: curve);
  }

  @override
  void didUpdateWidget(covariant SpectrumSeekBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.spectrumStream != widget.spectrumStream) {
      _clearLiveData();
      _subscribe();
    }

    if (oldWidget.smoothing != widget.smoothing) {
      _smoother = SpectrumSmoother(widget.smoothing);
    }

    if (oldWidget.animationDuration != widget.animationDuration) {
      _animationController.duration = _safeDuration(widget.animationDuration);
    }

    if (oldWidget.animationCurve != widget.animationCurve) {
      _replaceAnimationCurve(widget.animationCurve);
    }

    if (!_dragging && oldWidget.effectiveProgress != widget.effectiveProgress) {
      _dragProgress = widget.effectiveProgress;
    }

    if (!widget.isPlaying) {
      _animationController.stop();
    }
  }

  void _subscribe() {
    final stream = widget.spectrumStream;
    if (stream == null) return;
    _subscription = stream.listen(_handleSpectrumFrame);
  }

  void _handleSpectrumFrame(List<double> frame) {
    if (!widget.isPlaying || !mounted) return;

    final target = List<double>.from(_smoother.update(frame), growable: false);
    final current = _currentFrame();
    final from = current;

    _liveFrame.value = SpectrumSeekBarLiveFrame(
      from: from.length == target.length
          ? from
          : List<double>.from(target, growable: false),
      to: target,
    );

    _animationController
      ..stop()
      ..forward(from: 0.0);
  }

  List<double> _currentFrame() {
    final frame = _liveFrame.value;
    final liveFrom = frame.from;
    final liveTo = frame.to;

    if (liveFrom.isEmpty) {
      return List<double>.from(liveTo, growable: false);
    }
    if (liveTo.isEmpty || liveFrom.length != liveTo.length) {
      return List<double>.from(liveFrom, growable: false);
    }

    final blend = _clampUnit(_frameBlend.value);
    if (blend <= 0.0) return List<double>.from(liveFrom, growable: false);
    if (blend >= 1.0) return List<double>.from(liveTo, growable: false);

    return List<double>.generate(
      liveTo.length,
      (index) => liveFrom[index] + (liveTo[index] - liveFrom[index]) * blend,
      growable: false,
    );
  }

  void _clearLiveData() {
    _subscription?.cancel();
    _subscription = null;
    _animationController.stop();
    _liveFrame.value = const SpectrumSeekBarLiveFrame();
    _smoother.reset();
  }

  void _onDragStart(DragStartDetails details, double width) {
    if (!widget.enabled) return;
    final value = _valueAt(details.localPosition.dx, width);
    final seekDetails = _seekDetails(value);
    _dragging = true;
    _dragProgress = value;
    widget.onChangeStart?.call(value);
    widget.onSeekStart?.call(seekDetails);
    widget.onChanged?.call(value);
    widget.onSeekUpdate?.call(seekDetails);
    setState(() {});
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (!widget.enabled || !_dragging) return;
    final value = _valueAt(details.localPosition.dx, width);
    if (value == _dragProgress) return;
    final seekDetails = _seekDetails(value);
    _dragProgress = value;
    widget.onChanged?.call(value);
    widget.onSeekUpdate?.call(seekDetails);
    setState(() {});
  }

  void _onDragEnd() {
    if (!_dragging) return;
    final value = _dragProgress;
    _dragging = false;
    final seekDetails = _seekDetails(value);
    widget.onChangeEnd?.call(value);
    widget.onSeek?.call(seekDetails);
    widget.onSeekEnd?.call(seekDetails);
    if (mounted) setState(() {});
  }

  void _onDragCancel() {
    if (!_dragging) return;
    final value = _dragProgress;
    _dragging = false;
    final seekDetails = _seekDetails(value);
    widget.onChangeEnd?.call(value);
    widget.onSeek?.call(seekDetails);
    widget.onSeekEnd?.call(seekDetails);
    if (mounted) setState(() {});
  }

  void _handleTap(Offset position, double width) {
    if (!widget.enabled) return;
    final value = _valueAt(position.dx, width);
    final seekDetails = _seekDetails(value);
    widget.onChangeStart?.call(value);
    widget.onSeekStart?.call(seekDetails);
    widget.onChanged?.call(value);
    widget.onSeekUpdate?.call(seekDetails);
    widget.onTap?.call(value);
    widget.onSeek?.call(seekDetails);
    widget.onChangeEnd?.call(value);
    widget.onSeekEnd?.call(seekDetails);
  }

  void _handleSemanticSeek(double delta) {
    if (!widget.enabled) return;
    final current = _visualProgress;
    final next = _clampUnit(current + delta);
    if (next == current) return;
    _dragProgress = next;
    final currentDetails = _seekDetails(current);
    final nextDetails = _seekDetails(next);
    widget.onChangeStart?.call(current);
    widget.onSeekStart?.call(currentDetails);
    widget.onChanged?.call(next);
    widget.onSeekUpdate?.call(nextDetails);
    widget.onChangeEnd?.call(next);
    widget.onSeek?.call(nextDetails);
    widget.onSeekEnd?.call(nextDetails);
    setState(() {});
  }

  SpectrumSeekDetails _seekDetails(double progress) {
    final safeProgress = _clampUnit(progress);
    final duration = widget.duration;
    final position = duration == null || duration.inMicroseconds <= 0
        ? null
        : Duration(
            microseconds: (duration.inMicroseconds * safeProgress).round(),
          );

    return SpectrumSeekDetails(
      progress: safeProgress,
      position: position,
      duration: duration,
    );
  }

  double _valueAt(double x, double width) {
    if (width <= 0.0) return 0.0;
    return _clampUnit(x / width);
  }

  static double _clampUnit(double value) {
    if (value.isNaN || value <= 0.0) return 0.0;
    if (!value.isFinite || value >= 1.0) return 1.0;
    return value;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _frameBlend.dispose();
    _animationController.dispose();
    _liveFrame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = _safeHeight(widget.height);
    final semanticValue = widget.duration != null
        ? _formatDuration(widget.position ?? Duration.zero, widget.duration!)
        : '${(_visualProgress * 100).round()}%';

    return Semantics(
      enabled: widget.enabled,
      slider: true,
      label: widget.semanticsLabel,
      value: semanticValue,
      increasedValue: '${(_clampUnit(_visualProgress + 0.05) * 100).round()}%',
      decreasedValue: '${(_clampUnit(_visualProgress - 0.05) * 100).round()}%',
      onIncrease: widget.enabled ? () => _handleSemanticSeek(0.05) : null,
      onDecrease: widget.enabled ? () => _handleSemanticSeek(-0.05) : null,
      child: RepaintBoundary(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: widget.enabled
              ? (details) {
                  final renderBox = context.findRenderObject()! as RenderBox;
                  _handleTap(details.localPosition, renderBox.size.width);
                }
              : null,
          onHorizontalDragStart: widget.enabled
              ? (details) {
                  final renderBox = context.findRenderObject()! as RenderBox;
                  _onDragStart(details, renderBox.size.width);
                }
              : null,
          onHorizontalDragUpdate: widget.enabled
              ? (details) {
                  final renderBox = context.findRenderObject()! as RenderBox;
                  _onDragUpdate(details, renderBox.size.width);
                }
              : null,
          onHorizontalDragEnd: widget.enabled ? (_) => _onDragEnd() : null,
          onHorizontalDragCancel: widget.enabled ? _onDragCancel : null,
          child: SizedBox(
            height: height,
            child: CustomPaint(
              painter: SpectrumSeekBarPainter(
                values: widget.values,
                progress: _visualProgress,
                style: widget.style,
                liveFrame: _liveFrame,
                liveOnly: widget.mode == SpectrumSeekBarMode.liveSpectrum,
                liveAnimation: _frameBlend,
                repaint: _liveRepaint,
              ),
            ),
          ),
        ),
      ),
    );
  }

  static double _safeHeight(double value) {
    if (value.isNaN || !value.isFinite || value <= 0.0) return 48.0;
    return value;
  }

  static String _formatDuration(Duration position, Duration duration) {
    final p = position.inSeconds < 0 ? 0 : position.inSeconds;
    final d = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final positionHours = p ~/ 3600;
    final durationHours = d ~/ 3600;

    String twoDigits(int value) => value.toString().padLeft(2, '0');

    if (durationHours > 0) {
      return '$positionHours:${twoDigits((p % 3600) ~/ 60)}:${twoDigits(p % 60)} of '
          '$durationHours:${twoDigits((d % 3600) ~/ 60)}:${twoDigits(d % 60)}';
    }
    return '${p ~/ 60}:${twoDigits(p % 60)} of '
        '${d ~/ 60}:${twoDigits(d % 60)}';
  }
}
