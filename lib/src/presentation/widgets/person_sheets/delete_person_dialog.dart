import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/person_deletion_copy.dart';

/// The confirmation before deleting a person (`ExcluirPessoa`): it says how
/// many records and recurrences, and which balance, go away with them.
/// Closes with true when the user taps "Excluir".
class DeletePersonDialog extends StatelessWidget {
  final Debtor person;

  /// See [PersonDeletionCopy]: null while the records are being counted.
  final int? recordCount;

  /// See [PersonDeletionCopy]: null while the recurrences are being counted.
  final int? recurrenceCount;

  const DeletePersonDialog({
    super.key,
    required this.person,
    required this.recordCount,
    required this.recurrenceCount,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final neutralColors = context.neutralColors;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: OweMeSpacing.s24,
        vertical: OweMeSpacing.s24,
      ),
      icon: Container(
        width: OweMeSizes.minTouchTarget,
        height: OweMeSizes.minTouchTarget,
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.delete_outline, size: 24, color: colorScheme.error),
      ),
      titlePadding: const EdgeInsets.fromLTRB(
        OweMeSpacing.s24,
        0,
        OweMeSpacing.s24,
        OweMeSpacing.s8,
      ),
      title: Text(
        'Excluir ${person.nickname}?',
        textAlign: TextAlign.center,
        style: OweMeTextStyles.tituloTela.copyWith(
          fontSize: 22,
          height: 28 / 22,
          color: neutralColors.tinta,
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        OweMeSpacing.s24,
        0,
        OweMeSpacing.s24,
        OweMeSpacing.s16,
      ),
      content: Text(
        PersonDeletionCopy.dialogMessage(
          recordCount: recordCount,
          recurrenceCount: recurrenceCount,
          balance: person.totalDebt,
        ),
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(textStyle: OweMeTextStyles.botaoTexto),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
            minimumSize: const Size(64, OweMeSizes.bottomActionButton),
            padding: const EdgeInsets.symmetric(horizontal: OweMeSpacing.s24),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Excluir'),
        ),
      ],
    );
  }
}
