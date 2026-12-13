import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/presentation/blocs/recurring_records/recurring_records_bloc.dart';
import 'package:owe_me/src/presentation/containers/recurring_records/edit_recurring_record_container.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/pages/recurring_records/edit_recurring_record_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_app_bar.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_list_row.dart';
import 'package:owe_me/src/presentation/widgets/shared/generated_records_listener.dart';

/// A person's "Repetições" (`PessoaRepeticoes`, `docs/design/proposta.md`
/// §3.7 C): "Ativa · N" and "Encerrada · N", then how to create one.
///
/// An active recurrence opens "Editar repetição"; the list loads again when
/// the user comes back, and after records were created in the background.
class RecurringRecordsPage extends StatelessWidget {
  const RecurringRecordsPage({super.key});

  Future<void> _edit(
    BuildContext context,
    RecurringOweRecord recurrence,
  ) async {
    final bloc = context.read<RecurringRecordsBloc>();
    final outcome = await EditRecurringRecordContainer.open(
      context,
      recurrence: recurrence,
      debtor: bloc.state.debtor,
    );
    if (outcome == null || bloc.isClosed || !context.mounted) return;
    bloc.add(const RecurringRecordsLoadRequested());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (outcome) {
            RecurrenceEditOutcome.saved => 'Repetição salva',
            RecurrenceEditOutcome.ended => 'Repetição encerrada',
          }),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return GeneratedRecordsListener(
      onGenerated: (_) => context.read<RecurringRecordsBloc>().add(
        const RecurringRecordsLoadRequested(),
      ),
      child: BlocBuilder<RecurringRecordsBloc, RecurringRecordsState>(
        builder: (context, state) {
          return Scaffold(
            appBar: RecordFlowAppBar(
              title: 'Repetições',
              subtitle: state.debtor.nickname,
              leading: RecordFlowLeading.back,
            ),
            body: switch (state.status) {
              FormStatus.success => _List(
                state: state,
                onTap: (recurrence) => _edit(context, recurrence),
              ),
              FormStatus.error => const _Message(
                'Não deu para abrir as repetições.',
              ),
              FormStatus.initial ||
              FormStatus.loading => const SizedBox.shrink(),
            },
          );
        },
      ),
    );
  }
}

class _List extends StatelessWidget {
  final RecurringRecordsState state;
  final ValueChanged<RecurringOweRecord> onTap;

  const _List({required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final today = state.today;
    final active = state.active;
    final ended = state.ended;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        OweMeSpacing.screenMargin,
        OweMeSpacing.s12,
        OweMeSpacing.screenMargin,
        OweMeSpacing.s16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (active.isNotEmpty) ...[
          _Section(
            title: 'Ativa · ${active.length}',
            children: [
              for (final recurrence in active)
                RecurrenceListRow(
                  recurrence: recurrence,
                  today: today,
                  onTap: () => onTap(recurrence),
                ),
            ],
          ),
          const SizedBox(height: OweMeSpacing.s20),
        ],
        if (ended.isNotEmpty) ...[
          _Section(
            title: 'Encerrada · ${ended.length}',
            children: [
              for (final recurrence in ended)
                RecurrenceListRow(recurrence: recurrence, today: today),
            ],
          ),
          const SizedBox(height: OweMeSpacing.s20),
        ],
        Text(
          'Para criar uma repetição, anote normalmente e, no Confira, toque '
          'em Repetir.',
          style: OweMeTextStyles.rotulo.copyWith(
            fontWeight: FontWeight.w400,
            color: context.neutralColors.tinta2,
          ),
        ),
      ],
    );
  }
}

/// "Ativa · 1" over its recurrences, in one card.
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: OweMeSpacing.s8,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: OweMeTextStyles.botaoTexto.copyWith(color: neutral.tinta2),
          ),
        ),
        Material(
          color: neutral.superficie,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: OweMeRadii.listBorder,
            side: BorderSide(color: neutral.fio),
          ),
          child: Column(
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: RecurrenceListRow.dividerIndent,
                    color: neutral.fio,
                  ),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String text;

  const _Message(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(OweMeSpacing.screenMargin),
      child: Text(
        text,
        style: OweMeTextStyles.corpo.copyWith(
          fontWeight: FontWeight.w400,
          color: context.neutralColors.tinta2,
        ),
      ),
    );
  }
}
