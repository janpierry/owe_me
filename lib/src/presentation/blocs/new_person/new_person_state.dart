part of 'new_person_bloc.dart';

enum NewPersonStatus {
  /// The user is typing the nickname.
  editing,

  /// The person is being saved.
  saving,

  /// The person was saved: the sheet closes with [NewPersonState.savedPerson].
  saved,

  /// Saving failed for a reason other than the nickname.
  saveFailed,
}

class NewPersonState extends Equatable {
  final ValidatableNicknameState nickname;
  final NewPersonStatus status;

  /// The person who already has the typed nickname, after saving was refused
  /// as a duplicate (#44). Null otherwise.
  final Debtor? nicknameTakenBy;

  /// The saved person, once [status] is [NewPersonStatus.saved].
  final Debtor? savedPerson;

  const NewPersonState({
    required this.nickname,
    this.status = NewPersonStatus.editing,
    this.nicknameTakenBy,
    this.savedPerson,
  });

  /// An empty nickname, invalid but with no error shown until the user types
  /// or submits.
  NewPersonState.initial()
    : this(
        nickname: ValidatableNicknameState(
          value: '',
          failure: NicknameRules.validate(''),
        ),
      );

  NewPersonState copyWith({
    ValidatableNicknameState? nickname,
    NewPersonStatus? status,
    Debtor? nicknameTakenBy,
    bool removeNicknameTakenBy = false,
    Debtor? savedPerson,
  }) {
    return NewPersonState(
      nickname: nickname ?? this.nickname,
      status: status ?? this.status,
      nicknameTakenBy: removeNicknameTakenBy
          ? null
          : (nicknameTakenBy ?? this.nicknameTakenBy),
      savedPerson: savedPerson ?? this.savedPerson,
    );
  }

  @override
  List<Object?> get props => [nickname, status, nicknameTakenBy, savedPerson];
}
