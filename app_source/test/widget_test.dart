import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foto_exacta/main.dart';

void main() {
  testWidgets('opens with picker, then compression controls', (tester) async {
    await tester.pumpWidget(const FotoExactaApp());
    // Show a short launch cover, then reveal functional controls.
    expect(find.text('Foto Exacta'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(find.byKey(const Key('selectPhoto')), findsOneWidget);
    expect(find.byKey(const Key('openPrivacy')), findsOneWidget);
    // The compression button is below the first viewport in a lazy ListView.
    await tester.scrollUntilVisible(
      find.byKey(const Key('compressPhoto')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('compressPhoto')), findsOneWidget);
    expect(find.byKey(const Key('savePhoto')), findsNothing);
  });
  testWidgets('privacy information is accessible inside the app', (tester) async {
    await tester.pumpWidget(const FotoExactaApp());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    await tester.tap(find.byKey(const Key('openPrivacy')));
    await tester.pumpAndSettle();
    expect(find.text('Privacidad y ayuda'), findsWidgets);
  });
}
