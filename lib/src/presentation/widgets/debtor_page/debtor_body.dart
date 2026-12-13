import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_section.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/person_balance_card.dart';
import 'package:owe_me/src/presentation/widgets/shared/new_record_fab.dart';

/// The person page (`Pessoa`): the balance card, the history by month and
/// "Anotar", with the person preselected (`docs/design/proposta.md` §5,
/// "Pessoa").
class DebtorBody extends StatelessWidget {
  final Debtor debtor;

  /// The pencil in the app bar, which opens the "Editar pessoa" sheet.
  final VoidCallback onEditPersonPressed;

  /// "Anotar": a new record for this person.
  final VoidCallback onNewRecordPressed;

  /// A tap on a record of the history, to edit it.
  final ValueChanged<MonetaryRecord> onRecordTap;

  /// A long press on a record of the history, to remove it.
  final ValueChanged<MonetaryRecord> onRecordLongPress;

  const DebtorBody({
    super.key,
    required this.debtor,
    required this.onEditPersonPressed,
    required this.onNewRecordPressed,
    required this.onRecordTap,
    required this.onRecordLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        // The title starts right after the back button, as drawn.
        titleSpacing: 0,
        title: Text(
          debtor.nickname,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Editar pessoa',
            onPressed: onEditPersonPressed,
          ),
        ],
        actionsPadding: const EdgeInsetsDirectional.only(end: OweMeSpacing.s8),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              OweMeSpacing.screenMargin,
              OweMeSpacing.s8,
              OweMeSpacing.screenMargin,
              OweMeSpacing.s16,
            ),
            sliver: SliverToBoxAdapter(
              child: PersonBalanceCard(person: debtor),
            ),
          ),
          const SliverToBoxAdapter(child: _HistoryTitle()),
          const SliverToBoxAdapter(child: SizedBox(height: OweMeSpacing.s12)),
          HistorySection(
            nickname: debtor.nickname,
            onRecordTap: onRecordTap,
            onRecordLongPress: onRecordLongPress,
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height:
                  MediaQuery.paddingOf(context).bottom + NewRecordFab.clearance,
            ),
          ),
        ],
      ),
      floatingActionButton: NewRecordFab(onPressed: onNewRecordPressed),
      floatingActionButtonLocation: NewRecordFab.location,
    );
  }
}

/// "Histórico", the title above the months.
class _HistoryTitle extends StatelessWidget {
  const _HistoryTitle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OweMeSpacing.screenMargin,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: OweMeSizes.minTouchTarget),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            header: true,
            child: Text(
              'Histórico',
              style: OweMeTextStyles.tituloSecao.copyWith(
                color: context.neutralColors.tinta,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
