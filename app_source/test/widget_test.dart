import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foto_exacta/main.dart';

void main() {
  testWidgets('opens with picker, then compression controls', (tester) async {
    await tester.pumpWidget(const FotoExactaApp());
    expect(find.text('Foto Exacta'), findsOneWidget);
    expect(find.byKey(const Key('selectPhoto')), findsOneWidget);
    // The compression button is below the first viewport in a lazy ListView.
    await tester.scrollUntilVisible(
      find.byKey(const Key('compressPhoto')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('compressPhoto')), findsOneWidget);
    expect(find.byKey(const Key('savePhoto')), findsNothing);
  });
}
