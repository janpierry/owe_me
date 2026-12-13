import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/presentation/widgets/shared/new_record_fab.dart';

void main() {
  Future<void> pumpFab(
    WidgetTester tester, {
    VoidCallback? onPressed,
    TextDirection textDirection = TextDirection.ltr,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    // A phone's home indicator: Material keeps the button clear of the view
    // padding.
    tester.view.padding = const FakeViewPadding(bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Directionality(
          textDirection: textDirection,
          child: Scaffold(
            floatingActionButton: NewRecordFab(onPressed: onPressed ?? () {}),
            floatingActionButtonLocation: NewRecordFab.location,
          ),
        ),
      ),
    );
  }

  Rect fabRect(WidgetTester tester) =>
      tester.getRect(find.byType(FloatingActionButton));

  group('NewRecordFab', () {
    testWidgets('reads "Anotar", with a pencil', (tester) async {
      await pumpFab(tester);

      expect(find.text('Anotar'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    });

    testWidgets('calls onPressed when tapped', (tester) async {
      var presses = 0;
      await pumpFab(tester, onPressed: () => presses++);

      await tester.tap(find.text('Anotar'));

      expect(presses, 1);
    });

    testWidgets('is 56 px tall', (tester) async {
      await pumpFab(tester);

      expect(fabRect(tester).height, 56);
    });

    testWidgets(
      'sits bottom right, 20 px from the side and 16 px above the safe area',
      (tester) async {
        await pumpFab(tester);

        expect(fabRect(tester).right, 390 - 20);
        expect(fabRect(tester).bottom, 844 - 34 - 16);
      },
    );

    testWidgets('sits bottom left in right-to-left text', (tester) async {
      await pumpFab(tester, textDirection: TextDirection.rtl);

      expect(fabRect(tester).left, 20);
    });
  });
}
