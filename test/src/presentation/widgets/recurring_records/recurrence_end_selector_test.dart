import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_end_selector.dart';

void main() {
  const palette = OweMePalette.light;
  late List<bool> changes;

  setUp(() => changes = []);

  Future<void> pumpSelector(
    WidgetTester tester, {
    required bool hasEnd,
    double width = 400,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: RecurrenceEndSelector(
                hasEnd: hasEnd,
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder segmentOf(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(Material));

  bool hasCheck(String label) => find
      .descendant(
        of: segmentOf(label).first,
        matching: find.byIcon(Icons.check),
      )
      .evaluate()
      .isNotEmpty;

  testWidgets('the one that is on has the ✓ and the light blue background', (
    tester,
  ) async {
    await pumpSelector(tester, hasEnd: false);

    expect(hasCheck('Sem fim'), isTrue);
    expect(hasCheck('Por meses'), isFalse);
    expect(
      tester.widget<Material>(segmentOf('Sem fim').first).color,
      palette.acentoFundo,
    );
    expect(
      tester.widget<Material>(segmentOf('Por meses').first).color,
      palette.superficie,
    );
  });

  testWidgets('reads as a choice of one, named "Até quando"', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpSelector(tester, hasEnd: true);

    expect(find.bySemanticsLabel('Até quando'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Por meses')),
      matchesSemantics(
        label: 'Por meses',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('a tap on the other one changes it; on the one that is on, '
      'nothing', (tester) async {
    await pumpSelector(tester, hasEnd: false);

    await tester.tap(find.text('Sem fim'));
    await tester.tap(find.text('Por meses'));

    expect(changes, [true]);
  });

  testWidgets('is 44 px tall', (tester) async {
    await pumpSelector(tester, hasEnd: false);

    expect(tester.getSize(find.byType(RecurrenceEndSelector)).height, 44);
  });

  testWidgets('too narrow for its labels, shrinks them rather than wrap', (
    tester,
  ) async {
    await pumpSelector(tester, hasEnd: true, width: 120);

    expect(tester.takeException(), isNull);
    final laidOut = tester.getSize(find.text('Por meses'));
    expect(
      tester.getRect(find.text('Por meses')).width,
      lessThan(laidOut.width),
    );
  });
}
