import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spectrum_seekbar/spectrum_seekbar.dart';

void main() {
  Widget host({
    double progress = 0.25,
    List<double> values = const <double>[0.1, 0.3, 0.8, 0.5],
    ValueChanged<double>? onChanged,
    ValueChanged<double>? onChangeStart,
    ValueChanged<double>? onChangeEnd,
    Stream<List<double>>? stream,
    bool enabled = true,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SpectrumSeekBar(
          values: values,
          progress: progress,
          spectrumStream: stream,
          onChanged: onChanged,
          onChangeStart: onChangeStart,
          onChangeEnd: onChangeEnd,
          enabled: enabled,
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
    final box = tester.renderObject<RenderBox>(find.byType(SpectrumSeekBar));
    await tester.tapAt(
      box.localToGlobal(Offset(box.size.width * 0.75, box.size.height / 2)),
    );
    expect(value, closeTo(0.75, 0.02));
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

    final box = tester.renderObject<RenderBox>(find.byType(SpectrumSeekBar));
    final start = box.localToGlobal(const Offset(10, 24));
    final end = box.localToGlobal(const Offset(220, 24));
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(end);
    await gesture.up();

    expect(events.first, 'start');
    expect(events, contains('change'));
    expect(events.last, 'end');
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
    expect(semantics.hasFlag(SemanticsFlag.isSlider), isTrue);
  });


  testWidgets('live spectrum mode reacts to successive audio frames', (tester) async {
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
      host(
        enabled: false,
        onChanged: (next) => value = next,
      ),
    );
    await tester.tap(find.byType(SpectrumSeekBar));
    expect(value, isNull);
  });
}
