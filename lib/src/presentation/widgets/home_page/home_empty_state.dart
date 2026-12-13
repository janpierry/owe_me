import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_message.dart';

/// The Home with no people yet. Its full design (`HomeVazia`, with the first
/// record) comes with #65.
class HomeEmptyState extends StatelessWidget {
  final VoidCallback onAddPerson;

  const HomeEmptyState({super.key, required this.onAddPerson});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;

    return HomeMessage(
      icon: Icons.menu_book_outlined,
      iconColor: neutral.tinta2,
      iconBackgroundColor: neutral.superficie2,
      title: 'Sua caderneta está em branco',
      body: 'Adicione uma pessoa para começar a anotar o que ela te deve.',
      action: FilledButton.icon(
        onPressed: onAddPerson,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Adicionar pessoa'),
      ),
    );
  }
}
