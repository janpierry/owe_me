import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/presentation/widgets/shared/person_avatar.dart';

void main() {
  group('PersonAvatar.initialsOf', () {
    test('takes the first letter of the first two words', () {
      expect(PersonAvatar.initialsOf('Ana Paula'), 'AP');
      expect(PersonAvatar.initialsOf('Maria da Silva'), 'MD');
    });

    test('takes one letter from a single word', () {
      expect(PersonAvatar.initialsOf('Bia'), 'B');
    });

    test('upper-cases the letters', () {
      expect(PersonAvatar.initialsOf('tio carlos'), 'TC');
      expect(PersonAvatar.initialsOf('ítalo'), 'Í');
    });

    test('ignores extra spaces', () {
      expect(PersonAvatar.initialsOf('  Ana   Paula  '), 'AP');
    });

    test('keeps a whole emoji as one letter', () {
      expect(PersonAvatar.initialsOf('👨‍👩‍👧 Família'), '👨‍👩‍👧F');
    });

    test('is empty for a blank nickname', () {
      expect(PersonAvatar.initialsOf('   '), '');
    });
  });

  group('PersonAvatar', () {
    Future<void> pumpAvatar(WidgetTester tester, PersonAvatar avatar) {
      return tester.pumpWidget(
        MaterialApp(
          theme: OweMeTheme.light,
          home: Scaffold(body: Center(child: avatar)),
        ),
      );
    }

    testWidgets('shows the initials on superficie2, in tinta', (tester) async {
      await pumpAvatar(tester, const PersonAvatar(nickname: 'Ana Paula'));

      final text = tester.widget<Text>(find.text('AP'));
      expect(text.style!.color, OweMePalette.light.tinta);
      expect(text.style!.fontWeight, FontWeight.w600);

      final box = tester.widget<Container>(find.byType(Container));
      final decoration = box.decoration! as BoxDecoration;
      expect(decoration.color, OweMePalette.light.superficie2);
      expect(decoration.shape, BoxShape.circle);
    });

    testWidgets('is 40 px with 14 px initials by default', (tester) async {
      await pumpAvatar(tester, const PersonAvatar(nickname: 'Bia'));

      expect(tester.getSize(find.byType(Container)), const Size(40, 40));
      expect(tester.widget<Text>(find.text('B')).style!.fontSize, 14);
    });

    testWidgets('is 28 px with 11 px initials when small', (tester) async {
      await pumpAvatar(
        tester,
        const PersonAvatar(nickname: 'Bia', size: PersonAvatarSize.small),
      );

      expect(tester.getSize(find.byType(Container)), const Size(28, 28));
      expect(tester.widget<Text>(find.text('B')).style!.fontSize, 11);
    });

    testWidgets('is hidden from screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAvatar(tester, const PersonAvatar(nickname: 'Ana Paula'));

      expect(find.bySemanticsLabel('AP'), findsNothing);
      handle.dispose();
    });
  });
}
