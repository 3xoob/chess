import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:chess/main.dart';

void main() {
  Future<void> setLargeSurface(WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1200, 2000);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });
  }

  testWidgets('Main menu renders core actions', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await setLargeSurface(tester);
    await tester.pumpWidget(const ChessApp());

    expect(find.text('Chess Arena'), findsOneWidget);
    expect(find.text('Play Public Match'), findsOneWidget);
    expect(find.text('Invite a Friend'), findsOneWidget);
    expect(find.text('Start Local Board'), findsOneWidget);
    expect(find.text('Play vs Bot'), findsOneWidget);
    expect(find.text('Play vs Bot (Offline)'), findsOneWidget);
    expect(find.text('Story Mode'), findsOneWidget);
  });

  testWidgets('Local game board renders controls', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await setLargeSurface(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: GameBoardScreen(localOnly: true),
      ),
    );

    expect(find.text('Game Board'), findsOneWidget);
    expect(find.text('Restart'), findsOneWidget);
    expect(find.text('Resign'), findsOneWidget);
  });

  testWidgets('Story mode renders chapters list', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await setLargeSurface(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: StoryModeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Story Mode'), findsOneWidget);
    expect(find.text('Chapter 1: The Opening Gate'), findsOneWidget);
  });
}
