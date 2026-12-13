import 'package:flutter/material.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';
import 'package:owe_me/src/presentation/widgets/shared/quick_action_button.dart';

class DebtorQuickActionSection extends StatelessWidget {
  final Debtor debtor;

  const DebtorQuickActionSection({super.key, required this.debtor});

  void _startRecord(BuildContext context, RecordKind kind) {
    RecordFlow.start(context, debtor: debtor, kind: kind, fromDebtorPage: true);
  }

  @override
  Widget build(BuildContext context) {
    // IntrinsicHeight + stretch: when one label grows (larger text scale or a
    // wrapped label), every button takes the height of the tallest one.
    return IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuickActionButton(
            label: 'Pagamento',
            icon: Icons.credit_card,
            onPressed: () => _startRecord(context, RecordKind.theyPaidMe),
          ),
          const SizedBox(width: 8),
          QuickActionButton(
            label: 'Crédito',
            icon: Icons.money_off_csred,
            onPressed: () => _startRecord(context, RecordKind.iOweThem),
          ),
          const SizedBox(width: 8),
          QuickActionButton(
            label: 'Débito',
            icon: Icons.attach_money,
            onPressed: () => _startRecord(context, RecordKind.theyOweMe),
          ),
        ],
      ),
    );
  }
}
