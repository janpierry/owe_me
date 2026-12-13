import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/enums/record_step.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_stepper.dart';

void main() {
  const palette = OweMePalette.light;
  const debtSteps = [
    RecordStep.value,
    RecordStep.description,
    RecordStep.review,
  ];

  Future<void> pumpStepper(
    WidgetTester tester, {
    List<RecordStep> steps = debtSteps,
    required RecordStep current,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(
          body: Center(
            child: RecordStepper(steps: steps, current: current),
          ),
        ),
      ),
    );
  }

  /// The circle drawn for the step numbered [number], when it shows the
  /// number (current and upcoming steps).
  BoxDecoration circleWithNumber(WidgetTester tester, int number) {
    final circle = tester.widget<Container>(
      find.ancestor(of: find.text('$number'), matching: find.byType(Container)),
    );
    return circle.decoration! as BoxDecoration;
  }

  /// The circles drawn with a ✓, for done steps.
  List<BoxDecoration> doneCircles(WidgetTester tester) => tester
      .widgetList<Container>(
        find.ancestor(
          of: find.byIcon(Icons.check),
          matching: find.byType(Container),
        ),
      )
      .map((circle) => circle.decoration! as BoxDecoration)
      .toList();

  /// The 16 px dashes between the steps, in order.
  List<Color> dashColors(WidgetTester tester) => tester
      .widgetList<Container>(find.byType(Container))
      .where((container) => container.constraints?.maxWidth == 16)
      .map((dash) => (dash.decoration! as BoxDecoration).color!)
      .toList();

  TextStyle labelStyle(WidgetTester tester, String label) =>
      tester.widget<Text>(find.text(label)).style!;

  group('RecordStepper', () {
    testWidgets('shows the named steps in order', (tester) async {
      await pumpStepper(tester, current: RecordStep.value);

      final positions = [
        'Valor',
        'Descrição',
        'Confira',
      ].map((label) => tester.getCenter(find.text(label)).dx).toList();
      expect(positions, orderedEquals([...positions]..sort()));
    });

    testWidgets('on the first step: current in blue, the rest outlined', (
      tester,
    ) async {
      await pumpStepper(tester, current: RecordStep.value);

      final current = circleWithNumber(tester, 1);
      expect(current.color, palette.acento);
      expect(
        tester.widget<Text>(find.text('1')).style!.color,
        palette.noAcento,
      );
      expect(labelStyle(tester, 'Valor').fontWeight, FontWeight.w600);
      expect(labelStyle(tester, 'Valor').color, palette.tinta);

      for (final number in [2, 3]) {
        final upcoming = circleWithNumber(tester, number);
        expect(upcoming.color, isNull);
        expect(upcoming.border!.top.color, palette.contorno);
      }
      expect(labelStyle(tester, 'Confira').fontWeight, FontWeight.w500);
      expect(labelStyle(tester, 'Confira').color, palette.tinta2);

      expect(find.byIcon(Icons.check), findsNothing);
      expect(dashColors(tester), [
        palette.contornoSuave,
        palette.contornoSuave,
      ]);
    });

    testWidgets('on the last step: the steps before it show a ✓', (
      tester,
    ) async {
      await pumpStepper(tester, current: RecordStep.review);

      expect(find.text('1'), findsNothing);
      expect(find.text('2'), findsNothing);
      final done = doneCircles(tester);
      expect(done, hasLength(2));
      expect(
        done.map((circle) => circle.color),
        everyElement(palette.acentoFundo),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.check).first).color,
        palette.acentoTexto,
      );
      expect(labelStyle(tester, 'Valor').fontWeight, FontWeight.w500);

      expect(circleWithNumber(tester, 3).color, palette.acento);
      expect(labelStyle(tester, 'Confira').fontWeight, FontWeight.w600);

      expect(dashColors(tester), [palette.acentoTexto, palette.acentoTexto]);
    });

    testWidgets('in the middle: done, current and upcoming at once', (
      tester,
    ) async {
      await pumpStepper(tester, current: RecordStep.description);

      expect(doneCircles(tester), hasLength(1));
      expect(circleWithNumber(tester, 2).color, palette.acento);
      expect(circleWithNumber(tester, 3).border!.top.color, palette.contorno);
      expect(dashColors(tester), [palette.acentoTexto, palette.contornoSuave]);
    });

    testWidgets('for a payment, shows only Valor and Confira', (tester) async {
      await pumpStepper(
        tester,
        steps: RecordStep.stepsFor(RecordKind.theyPaidMe),
        current: RecordStep.value,
      );

      expect(find.text('Valor'), findsOneWidget);
      expect(find.text('Descrição'), findsNothing);
      expect(find.text('Confira'), findsOneWidget);
      expect(circleWithNumber(tester, 2).border!.top.color, palette.contorno);
    });

    testWidgets('tells screen readers which step of how many', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpStepper(tester, current: RecordStep.value);
      expect(find.bySemanticsLabel('Passo 1 de 3'), findsOneWidget);

      await pumpStepper(tester, current: RecordStep.review);
      expect(find.bySemanticsLabel('Passo 3 de 3'), findsOneWidget);

      await pumpStepper(
        tester,
        steps: RecordStep.stepsFor(RecordKind.theyPaidMe),
        current: RecordStep.value,
      );
      expect(find.bySemanticsLabel('Passo 1 de 2'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Valor')),
        isSemantics(label: 'Valor', isSelected: true),
      );

      semantics.dispose();
    });

    testWidgets('fits a narrow header at a large text scale', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OweMeTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 300,
                  child: RecordStepper(
                    steps: debtSteps,
                    current: RecordStep.value,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(RecordStepper)).width,
        lessThanOrEqualTo(300),
      );
    });
  });

  group('RecordStep.stepsFor', () {
    test('debts go through the three steps', () {
      expect(RecordStep.stepsFor(RecordKind.theyOweMe), debtSteps);
      expect(RecordStep.stepsFor(RecordKind.iOweThem), debtSteps);
    });

    test('payments skip the description', () {
      expect(RecordStep.stepsFor(RecordKind.theyPaidMe), [
        RecordStep.value,
        RecordStep.review,
      ]);
    });
  });
}
