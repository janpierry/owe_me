import 'package:flutter/material.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_message.dart';

/// The Home when the people couldn't be loaded (`HomeErro`).
class HomeErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const HomeErrorState({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return HomeMessage(
      icon: Icons.error_outline,
      iconColor: colorScheme.error,
      iconBackgroundColor: colorScheme.errorContainer,
      title: 'Não deu para abrir sua caderneta',
      body:
          'Seus dados continuam salvos neste aparelho. Tente de novo; se não '
          'resolver, feche e abra o app.',
      actions: [
        FilledButton.icon(
          style: HomeMessage.primaryButtonStyle,
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar de novo'),
        ),
      ],
    );
  }
}
