import 'package:flutter_test/flutter_test.dart';

import 'package:spectrum_seekbar_example/main.dart';

void main() {
  testWidgets('example app builds', (WidgetTester tester) async {
    await tester.pumpWidget(const SpectrumSeekbarExampleApp());

    expect(find.text('Spectrum Seekbar'), findsOneWidget);
    expect(find.text('Live Spectrum'), findsOneWidget);
  });
}
