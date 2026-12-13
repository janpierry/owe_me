import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';
import 'package:owe_me/src/presentation/containers/debtor_container.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/person_nickname_field.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_sheet.dart';

/// What the "Nova pessoa" sheet offers when the nickname is already taken.
enum NewPersonDuplicateAction {
  /// `Abrir <apelido>`: closes the sheet and opens that person's page (#44).
  /// Where the sheet adds someone to the list, such as Home.
  open,

  /// `Usar <apelido>`: closes the sheet with that person, as if they had just
  /// been added. Where the sheet picks someone for a record: the record
  /// flow's first step.
  use,
}

/// The "Nova pessoa" sheet (`NovaPessoa`, `NovaPessoaErro`). Closes with the
/// saved [Debtor].
///
/// When the nickname is taken, the main button offers that person instead,
/// as [onDuplicate] says. Open it through `NewPersonSheetContainer.show`,
/// which provides its [NewPersonBloc].
class NewPersonSheet extends StatefulWidget {
  final NewPersonDuplicateAction onDuplicate;

  const NewPersonSheet({
    super.key,
    this.onDuplicate = NewPersonDuplicateAction.open,
  });

  @override
  State<NewPersonSheet> createState() => _NewPersonSheetState();
}

class _NewPersonSheetState extends State<NewPersonSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _listen(BuildContext context, NewPersonState state) {
    if (state.status == NewPersonStatus.saved) {
      Navigator.of(context).pop(state.savedPerson);
    }
  }

  void _takeExisting(Debtor person) {
    final navigator = Navigator.of(context);
    switch (widget.onDuplicate) {
      case NewPersonDuplicateAction.open:
        navigator.pop();
        navigator.push(
          MaterialPageRoute(builder: (_) => DebtorContainer(debtor: person)),
        );
      case NewPersonDuplicateAction.use:
        navigator.pop(person);
    }
  }

  String _takeExistingLabel(Debtor person) => switch (widget.onDuplicate) {
    NewPersonDuplicateAction.open => 'Abrir ${person.nickname}',
    NewPersonDuplicateAction.use => 'Usar ${person.nickname}',
  };

  /// "Usar outro apelido": back to "Adicionar", with the typed nickname
  /// selected so the next keystroke replaces it.
  void _useAnotherNickname() {
    context.read<NewPersonBloc>().add(const NewPersonDuplicateDismissed());
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NewPersonBloc, NewPersonState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _listen,
      builder: (context, state) {
        final bloc = context.read<NewPersonBloc>();
        final takenBy = state.nicknameTakenBy;

        return OweMeSheet(
          title: 'Nova pessoa',
          children: [
            PersonNicknameField(
              controller: _controller,
              focusNode: _focusNode,
              helperText: 'Como você chama essa pessoa no dia a dia',
              errorText: personNicknameErrorText(
                nickname: state.nickname,
                nicknameTakenBy: takenBy,
                saveFailed: state.status == NewPersonStatus.saveFailed,
              ),
              onChanged: (nickname) =>
                  bloc.add(NewPersonNicknameChanged(nickname)),
              onSubmitted: () => bloc.add(const NewPersonSubmitted()),
            ),
            if (takenBy == null)
              FilledButton(
                style: OweMeSheet.primaryButtonStyle,
                onPressed: () => bloc.add(const NewPersonSubmitted()),
                child: const Text('Adicionar'),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  FilledButton(
                    style: OweMeSheet.primaryButtonStyle,
                    onPressed: () => _takeExisting(takenBy),
                    child: Text(
                      _takeExistingLabel(takenBy),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      textStyle: OweMeTextStyles.botaoTexto,
                    ),
                    onPressed: _useAnotherNickname,
                    child: const Text('Usar outro apelido'),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}
