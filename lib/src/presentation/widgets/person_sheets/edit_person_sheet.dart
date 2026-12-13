import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/edit_person/edit_person_bloc.dart';
import 'package:owe_me/src/presentation/models/edit_person_result.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/delete_person_dialog.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/person_deletion_copy.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/person_nickname_field.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_sheet.dart';

/// The "Editar pessoa" sheet (`EditarPessoa`): renames [person], or deletes
/// them after the confirmation dialog (`ExcluirPessoa`). Closes with an
/// [EditPersonResult], or null when nothing changed.
///
/// Open it through `EditPersonSheetContainer.show`, which provides its
/// [EditPersonBloc].
class EditPersonSheet extends StatefulWidget {
  final Debtor person;

  const EditPersonSheet({super.key, required this.person});

  @override
  State<EditPersonSheet> createState() => _EditPersonSheetState();
}

class _EditPersonSheetState extends State<EditPersonSheet> {
  late final _controller = TextEditingController(text: widget.person.nickname);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _listen(BuildContext context, EditPersonState state) {
    final navigator = Navigator.of(context);
    switch (state.status) {
      case EditPersonStatus.saved:
        navigator.pop(PersonRenamed(state.savedPerson!));
      case EditPersonStatus.unchanged:
        navigator.pop();
      case EditPersonStatus.deleted:
        navigator.pop(const PersonDeleted());
      case EditPersonStatus.editing ||
          EditPersonStatus.saving ||
          EditPersonStatus.saveFailed ||
          EditPersonStatus.deleting ||
          EditPersonStatus.deleteFailed:
        break;
    }
  }

  Future<void> _confirmDelete() async {
    final bloc = context.read<EditPersonBloc>();
    // Close the keyboard so the dialog sits in the middle of the screen.
    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DeletePersonDialog(
        person: widget.person,
        recordCount: bloc.state.recordCount,
        recurrenceCount: bloc.state.recurrenceCount,
      ),
    );
    if (confirmed == true) {
      bloc.add(const EditPersonDeleteConfirmed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final neutralColors = context.neutralColors;
    final errorColor = Theme.of(context).colorScheme.error;

    return BlocConsumer<EditPersonBloc, EditPersonState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _listen,
      builder: (context, state) {
        final bloc = context.read<EditPersonBloc>();
        final note = PersonDeletionCopy.sheetNote(
          recordCount: state.recordCount,
          recurrenceCount: state.recurrenceCount,
          balance: widget.person.totalDebt,
        );

        return OweMeSheet(
          title: 'Editar pessoa',
          children: [
            PersonNicknameField(
              controller: _controller,
              errorText: personNicknameErrorText(
                nickname: state.nickname,
                nicknameTakenBy: state.nicknameTakenBy,
                saveFailed: state.status == EditPersonStatus.saveFailed,
              ),
              onChanged: (nickname) =>
                  bloc.add(EditPersonNicknameChanged(nickname)),
              onSubmitted: () => bloc.add(const EditPersonSubmitted()),
            ),
            FilledButton(
              style: OweMeSheet.primaryButtonStyle,
              onPressed: () => bloc.add(const EditPersonSubmitted()),
              child: const Text('Salvar'),
            ),
            const Divider(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: errorColor,
                    textStyle: OweMeTextStyles.botaoTexto,
                    padding: const EdgeInsets.symmetric(
                      horizontal: OweMeSpacing.s12,
                    ),
                  ),
                  onPressed: _confirmDelete,
                  icon: const Icon(Icons.delete_outline, size: 20),
                  label: Text(
                    'Excluir ${widget.person.nickname}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (state.status == EditPersonStatus.deleteFailed)
                  _DeleteNote(
                    'Não foi possível excluir. Tente de novo.',
                    color: errorColor,
                  )
                else if (note != null)
                  _DeleteNote(note, color: neutralColors.tinta2),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// The line under `Excluir <apelido>`: what goes away with the person, or
/// why deleting failed.
class _DeleteNote extends StatelessWidget {
  final String text;
  final Color color;

  const _DeleteNote(this.text, {required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: OweMeSpacing.s12),
      child: Text(
        text,
        style: OweMeTextStyles.secundario.copyWith(color: color),
      ),
    );
  }
}
