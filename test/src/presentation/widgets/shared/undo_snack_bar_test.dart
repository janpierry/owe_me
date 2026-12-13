import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/presentation/navigation/app_route_observer.dart';
import 'package:owe_me/src/presentation/widgets/shared/undo_snack_bar.dart';

void main() {
  late int undos;

  setUp(() => undos = 0);

  /// A screen with a button that confirms a change with [UndoSnackBar], and
  /// one that opens another screen over it.
  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        navigatorObservers: [appRouteObserver],
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => UndoSnackBar.show(
                    context,
                    message: 'Anotação excluída: Cinema, R\$ 45,00',
                    onUndo: () => undos++,
                  ),
                  child: const Text('Excluir'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => Scaffold(
                        appBar: AppBar(),
                        body: const Text('Outra tela'),
                      ),
                    ),
                  ),
                  child: const Text('Abrir'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the message with "Desfazer", which undoes once and '
      'closes it', (tester) async {
    await pumpScreen(tester);
    await confirm(tester);

    expect(find.text('Anotação excluída: Cinema, R\$ 45,00'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(undos, 1);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('replaces the snackbar on screen', (tester) async {
    await pumpScreen(tester);
    ScaffoldMessenger.of(tester.element(find.text('Excluir')))
        .showSnackBar(const SnackBar(content: Text('Valor copiado')));
    await tester.pumpAndSettle();

    await confirm(tester);

    expect(find.text('Valor copiado'), findsNothing);
    expect(find.text('Desfazer'), findsOneWidget);
  });

  testWidgets('stays 8 seconds, to give time to reach "Desfazer", then '
      'closes on its own', (tester) async {
    await pumpScreen(tester);
    await confirm(tester);

    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).duration,
      const Duration(seconds: 8),
    );
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('Desfazer'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('with a screen reader, stays until the user acts, to give '
      'them time to reach "Desfazer"', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpScreen(tester);
    await confirm(tester);

    await tester.pump(const Duration(seconds: 30));

    expect(find.text('Desfazer'), findsOneWidget);
  });

  testWidgets('opening another screen over it closes it, without undoing', (
    tester,
  ) async {
    await pumpScreen(tester);
    await confirm(tester);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Outra tela'), findsOneWidget);
    expect(find.text('Desfazer'), findsNothing);
    expect(undos, 0);

    // Back on the screen, it doesn't come back either.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Desfazer'), findsNothing);
  });

  testWidgets('leaving the screen it was shown on closes it', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    UndoSnackBar.show(
      tester.element(find.text('Outra tela')),
      message: 'Anotado: R\$ 32,00 para Ana',
      onUndo: () => undos++,
    );
    await tester.pumpAndSettle();
    expect(find.text('Desfazer'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Excluir'), findsOneWidget);
    expect(find.text('Desfazer'), findsNothing);
    expect(undos, 0);
  });
}
