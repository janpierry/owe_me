import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_message.dart';

/// The Home with no people yet (`HomeVazia`): the way in is the first record,
/// which creates its person on the way; adding someone alone is the second
/// option.
class HomeEmptyState extends StatelessWidget {
  /// "Fazer a primeira anotação": the record flow, which asks for the new
  /// person's name (`PrimeiraAnotacao`).
  final VoidCallback onFirstRecord;

  /// "Só adicionar uma pessoa": the "Nova pessoa" sheet.
  final VoidCallback onAddPerson;

  const HomeEmptyState({
    super.key,
    required this.onFirstRecord,
    required this.onAddPerson,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;

    return HomeMessage(
      icon: Icons.menu_book_outlined,
      iconColor: neutral.tinta2,
      iconBackgroundColor: neutral.superficie2,
      title: 'Sua caderneta está em branco',
      body:
          'Anote o que você comprou para alguém. Se a pessoa ainda não está '
          'aqui, ela é criada na mesma tela.',
      actions: [
        FilledButton.icon(
          style: HomeMessage.primaryButtonStyle,
          onPressed: onFirstRecord,
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Fazer a primeira anotação'),
        ),
        TextButton(
          style: HomeMessage.secondaryButtonStyle,
          onPressed: onAddPerson,
          child: const Text('Só adicionar uma pessoa'),
        ),
      ],
    );
  }
}
