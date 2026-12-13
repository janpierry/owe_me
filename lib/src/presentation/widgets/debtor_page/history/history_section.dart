import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/models/history/build_history.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_empty.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_list.dart';

/// The person's history as a sliver, from [DebtorBloc]: by month once
/// loaded, the empty card when there are no records, or a short message when
/// loading fails. While loading it shows nothing: the records are local and
/// arrive before a spinner would be seen.
class HistorySection extends StatelessWidget {
  final String nickname;
  final ValueChanged<MonetaryRecord> onRecordTap;
  final ValueChanged<MonetaryRecord> onRecordLongPress;

  const HistorySection({
    super.key,
    required this.nickname,
    required this.onRecordTap,
    required this.onRecordLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DebtorBloc, DebtorState>(
      buildWhen: (previous, current) =>
          current is DebtorMonetaryRecordHistoryState,
      builder: (context, state) {
        switch (state) {
          case DebtorMonetaryRecordHistoryLoaded(
            :final monetaryRecordHistory,
            :final expandedMonths,
            :final recurrences,
          ):
            final now = DateTime.now();
            return HistoryList(
              items: buildHistory(
                monetaryRecordHistory,
                now: now,
                expandedMonths: expandedMonths,
                recurrences: recurrences,
              ),
              now: now,
              onRecordTap: onRecordTap,
              onRecordLongPress: onRecordLongPress,
              onMonthToggled: (month) => context.read<DebtorBloc>().add(
                DebtorHistoryMonthToggled(month: month),
              ),
            );
          case DebtorMonetaryRecordHistoryEmpty():
            return SliverToBoxAdapter(child: HistoryEmpty(nickname: nickname));
          case DebtorMonetaryRecordHistoryError():
            return SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OweMeSpacing.screenMargin,
                ),
                child: Text(
                  'Não deu para abrir o histórico.',
                  style: OweMeTextStyles.corpo.copyWith(
                    fontWeight: FontWeight.w400,
                    color: context.neutralColors.tinta2,
                  ),
                ),
              ),
            );
          default:
            return const SliverToBoxAdapter(child: SizedBox.shrink());
        }
      },
    );
  }
}
