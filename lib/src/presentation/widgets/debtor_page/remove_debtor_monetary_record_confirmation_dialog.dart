import 'package:flutter/material.dart';
import 'package:owe_me/src/presentation/widgets/shared/remove_confirmation_dialog.dart';

/// Asks before deleting a record from a person's page. Every kind of record,
/// a payment included, is an "anotação" on screen (§3.2).
class RemoveDebtorMonetaryRecordConfirmationDialog extends StatelessWidget {
  final VoidCallback? onRemoveMonetaryRecordPressed;

  const RemoveDebtorMonetaryRecordConfirmationDialog({
    super.key,
    this.onRemoveMonetaryRecordPressed,
  });

  @override
  Widget build(BuildContext context) {
    return RemoveConfirmationDialog(
      title: 'Excluir esta anotação?',
      description:
          'Ela sai do histórico e o saldo é recalculado. Não dá para desfazer.',
      onRemovePressed: onRemoveMonetaryRecordPressed,
    );
  }
}
