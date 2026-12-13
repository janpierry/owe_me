import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/presentation/navigation/app_route_observer.dart';
import 'package:owe_me/src/presentation/widgets/shared/route_return_listener.dart';

void main() {
  late int returns;

  setUp(() => returns = 0);

  /// A screen with the listener and a button that opens another one over it.
  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [appRouteObserver],
        home: RouteReturnListener(
          onReturn: () => returns++,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(),
                      body: const Text('Outra tela'),
                    ),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('tells nothing while the screen stays on top', (tester) async {
    await pumpScreen(tester);
    await tester.pumpAndSettle();

    expect(returns, 0);
  });

  testWidgets('tells each time the screen opened over it closes', (
    tester,
  ) async {
    await pumpScreen(tester);

    for (var time = 1; time <= 2; time++) {
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      expect(returns, time - 1);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(returns, time);
    }
  });
}
