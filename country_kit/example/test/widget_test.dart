import 'package:country_kit/country_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:country_kit_example/main.dart';

void main() {
  setUp(CountryFlag.resetAssetCache);

  // The country list renders SvgPictures whose vector_graphics decoding may
  // leave pending work, so these tests use bounded pump()s, never
  // pumpAndSettle.
  testWidgets('country selector tab shows searchable list', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();
    await tester.pump();

    expect(find.text('Country selector'), findsOneWidget);
    expect(find.text('Phone picker'), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.text('Afghanistan'), findsOneWidget);
    expect(find.byType(ListTile), findsWidgets);

    await tester.enterText(find.byType(TextField), 'alger');
    await tester.pump();
    await tester.pump();

    expect(find.text('Algeria'), findsOneWidget);
    expect(find.text('Afghanistan'), findsNothing);
  });

  testWidgets('search results are relevance-ranked', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'ind');
    await tester.pump();
    await tester.pump();

    // India must lead; British Indian Ocean Territory is only a word-start
    // match and has to come after it.
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect((tiles.first.title! as Text).data, 'India');
  });

  testWidgets('phone field formats as you type', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Phone picker'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.enterText(find.byType(TextField), '5551234567890');
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    final text = field.controller!.text;
    // Capped at the country's max length and grouped by its mask, so the
    // raw digits must not survive verbatim.
    expect(text, isNotEmpty);
    expect(text, isNot('5551234567890'));
  });

  testWidgets('phone picker tab shows dial code prefix', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Phone picker'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byIcon(Icons.arrow_drop_down), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    // Dial code depends on the test environment locale, so only assert that
    // some dial code is displayed.
    expect(find.textContaining('+'), findsWidgets);
  });
}
