part of 'edit_person_bloc.dart';

sealed class EditPersonEvent extends Equatable {
  const EditPersonEvent();

  @override
  List<Object?> get props => [];
}

/// The sheet opened for [person]. Sent first, by the container.
final class EditPersonStarted extends EditPersonEvent {
  final Debtor person;

  const EditPersonStarted(this.person);

  @override
  List<Object?> get props => [person];
}

/// The user typed in the nickname field.
final class EditPersonNicknameChanged extends EditPersonEvent {
  final String nickname;

  const EditPersonNicknameChanged(this.nickname);

  @override
  List<Object?> get props => [nickname];
}

/// The user tapped "Salvar" or the keyboard's ✓.
final class EditPersonSubmitted extends EditPersonEvent {
  const EditPersonSubmitted();
}

/// The user confirmed "Excluir" in the delete dialog.
final class EditPersonDeleteConfirmed extends EditPersonEvent {
  const EditPersonDeleteConfirmed();
}
