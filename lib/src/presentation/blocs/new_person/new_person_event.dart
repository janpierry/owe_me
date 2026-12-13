part of 'new_person_bloc.dart';

sealed class NewPersonEvent extends Equatable {
  const NewPersonEvent();

  @override
  List<Object?> get props => [];
}

/// The user typed in the nickname field.
final class NewPersonNicknameChanged extends NewPersonEvent {
  final String nickname;

  const NewPersonNicknameChanged(this.nickname);

  @override
  List<Object?> get props => [nickname];
}

/// The user tapped "Adicionar" or the keyboard's ✓.
final class NewPersonSubmitted extends NewPersonEvent {
  const NewPersonSubmitted();
}

/// The user tapped "Usar outro apelido" after a duplicate.
final class NewPersonDuplicateDismissed extends NewPersonEvent {
  const NewPersonDuplicateDismissed();
}
