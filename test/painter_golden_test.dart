import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spectrum_seekbar/spectrum_seekbar.dart';

void main() {
  testWidgets('primary visual design renders without exceptions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Color(0xFF121216),
          body: Center(
            child: SizedBox(
              width: 320,
              child: SpectrumSeekBar(
                values: <double>[
                  0.12,
                  0.35,
                  0.75,
                  0.48,
                  0.92,
                  0.4,
                  0.68,
                  0.2,
                  0.56,
                  0.83,
                ],
                progress: 0.48,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SpectrumSeekBar), findsOneWidget);
  });
}
