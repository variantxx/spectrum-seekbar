import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spectrum_seekbar/spectrum_seekbar.dart';

void main() {
  Widget host({
    double progress = 0.25,
    List<double> values = const <double>[0.1, 0.3, 0.8, 0.5],
    ValueChanged<double>? onChanged,
    ValueChanged<double>? onChangeStart,
    ValueChanged<double>? onChangeEnd,
    SpectrumSeekCallback? onSeek,
    SpectrumSeekCallback? onSeekStart,
    SpectrumSeekCallback? onSeekUpdate,
    SpectrumSeekCallback? onSeekEnd,
    Stream<List<double>>? stream,
    bool enabled = true,
    Duration? duration,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: SpectrumSeekBar(
              values: values,
              progress: progress,
              duration: duration,
              spectrumStream: stream,
              onChanged: onChanged,
              onChangeStart: onChangeStart,
              onChangeEnd: onChangeEnd,
              onSeek: onSeek,
              onSeekStart: onSeekStart,
              onSeekUpdate: onSeekUpdate,
              onSeekEnd: onSeekEnd,
              enabled: enabled,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('clamps invalid progress', (tester) async {
    await tester.pumpWidget(host(progress: double.nan));
    expect(find.byType(SpectrumSeekBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap seeking reports a normalized value', (tester) async {
    double? value;
    await tester.pumpWidget(host(onChanged: (next) => value = next));
    final rect = tester.getRect(find.byType(SpectrumSeekBar));
    await tester.tapAt(Offset(rect.left + rect.width * 0.75, rect.center.dy));
    expect(value, closeTo(0.75, 0.02));
  });

  testWidgets('tap seeking reports rich seek details', (tester) async {
    SpectrumSeekDetails? details;
    await tester.pumpWidget(
      host(
        duration: const Duration(seconds: 200),
        onSeek: (next) => details = next,
      ),
    );
    final rect = tester.getRect(find.byType(SpectrumSeekBar));
    await tester.tapAt(Offset(rect.left + rect.width * 0.25, rect.center.dy));

    expect(details?.progress, closeTo(0.25, 0.02));
    expect(details?.position, const Duration(seconds: 50));
    expect(details?.duration, const Duration(seconds: 200));
  });

  testWidgets('drag emits start, changes, and end', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(
      host(
        onChangeStart: (_) => events.add('start'),
        onChanged: (_) => events.add('change'),
        onChangeEnd: (_) => events.add('end'),
      ),
    );

    final rect = tester.getRect(find.byType(SpectrumSeekBar));
    final start = Offset(rect.left + 10, rect.center.dy);
    final end = Offset(rect.left + 220, rect.center.dy);
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(end);
    await gesture.up();

    expect(events.first, 'start');
    expect(events, contains('change'));
    expect(events.last, 'end');
  });

  testWidgets('drag emits rich seek details', (tester) async {
    final events = <String>[];
    SpectrumSeekDetails? committed;
    await tester.pumpWidget(
      host(
        onSeekStart: (_) => events.add('start'),
        onSeekUpdate: (_) => events.add('update'),
        onSeekEnd: (_) => events.add('end'),
        onSeek: (details) => committed = details,
      ),
    );

    final rect = tester.getRect(find.byType(SpectrumSeekBar));
    final start = Offset(rect.left + 10, rect.center.dy);
    final end = Offset(rect.left + 220, rect.center.dy);
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(end);
    await gesture.up();

    expect(events.first, 'start');
    expect(events, contains('update'));
    expect(events.last, 'end');
    expect(committed?.progress, closeTo(220 / 320, 0.02));
  });

  testWidgets('live stream is player agnostic', (tester) async {
    final controller = StreamController<List<double>>();
    addTearDown(controller.close);

    await tester.pumpWidget(host(stream: controller.stream));
    controller.add(<double>[1.0, 0.5, 0.2, 0.8]);
    await tester.pump();
    expect(find.byType(SpectrumSeekBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('semantic slider is exposed', (tester) async {
    await tester.pumpWidget(host());
    final semantics = tester.getSemantics(find.byType(SpectrumSeekBar));
    expect(semantics.label, 'Audio progress');
    expect(semantics.flagsCollection.isSlider, isTrue);
  });

  testWidgets('live spectrum mode reacts to successive audio frames', (
    tester,
  ) async {
    final controller = StreamController<List<double>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      host(values: const <double>[], stream: controller.stream),
    );

    controller.add(<double>[0.05, 0.2, 0.5, 0.9]);
    await tester.pump();
    controller.add(<double>[0.9, 0.4, 0.15, 0.02]);
    await tester.pump(const Duration(milliseconds: 40));

    expect(tester.takeException(), isNull);
  });

  testWidgets('live spectrum mode accepts an empty waveform', (tester) async {
    final controller = StreamController<List<double>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      host(values: const <double>[], stream: controller.stream),
    );
    controller.add(<double>[0.2, 0.8, 0.4, 0.6]);
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.byType(SpectrumSeekBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zero and invalid dimensions do not throw', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const SizedBox(
            width: double.infinity,
            child: SpectrumSeekBar(height: 0),
          ),
        ),
      ),
    );
    expect(find.byType(SpectrumSeekBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled seekbar ignores taps', (tester) async {
    double? value;
    await tester.pumpWidget(
      host(enabled: false, onChanged: (next) => value = next),
    );
    await tester.tap(find.byType(SpectrumSeekBar));
    expect(value, isNull);
  });
}
