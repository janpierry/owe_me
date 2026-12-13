import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/containers/debtor_container.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';

class DebtorListItem extends StatelessWidget {
  final Debtor debtor;

  const DebtorListItem({super.key, required this.debtor});

  void _navigateToDebtorPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => DebtorContainer(debtor: debtor)),
    );
  }

  void _startRecord(BuildContext context, RecordKind kind) {
    RecordFlow.start(context, debtor: debtor, kind: kind);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 1,
      borderRadius: BorderRadius.circular(12),
      color: OweMeColors.surfaceWhite,
      child: InkWell(
        onTap: () => _navigateToDebtorPage(context),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(debtor.nickname, style: OweMeTextStyles.subtitle),
                    const SizedBox(width: 8),
                    Text(
                      MoneyFormatter.toStringCurrency(debtor.totalDebt),
                      style: OweMeTextStyles.body,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _startRecord(context, RecordKind.theyPaidMe),
                icon: const Icon(
                  Icons.credit_card,
                  color: OweMeColors.primaryBlue,
                ),
              ),
              IconButton(
                onPressed: () => _startRecord(context, RecordKind.iOweThem),
                icon: const Icon(
                  Icons.money_off_csred,
                  color: OweMeColors.primaryBlue,
                ),
              ),
              IconButton(
                onPressed: () => _startRecord(context, RecordKind.theyOweMe),
                icon: const Icon(
                  Icons.attach_money,
                  color: OweMeColors.primaryBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
