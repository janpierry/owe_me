part of 'edit_person_bloc.dart';

enum EditPersonStatus {
  /// The user is editing the nickname.
  editing,

  /// The new nickname is being saved.
  saving,

  /// The person was renamed: the sheet closes with
  /// [EditPersonState.savedPerson].
  saved,

  /// "Salvar" with the nickname the person already had: the sheet just closes.
  unchanged,

  /// Saving failed for a reason other than the nickname.
  saveFailed,

  /// The person is being deleted.
  deleting,

  /// The person was deleted: the sheet closes and the caller leaves their page.
  deleted,

  /// Deleting failed.
  deleteFailed,
}

class EditPersonState extends Equatable {
  final ValidatableNicknameState nickname;
  final EditPersonStatus status;

  /// How many records go away with the person, for the delete warning. Null
  /// while loading, or if they couldn't be counted.
  final int? recordCount;

  /// How many recurrences, active and ended, go away with the person. Null
  /// while loading, or if they couldn't be counted.
  final int? recurrenceCount;

  /// The other person who already has the typed nickname, after saving was
  /// refused as a duplicate (#44). Null otherwise.
  final Debtor? nicknameTakenBy;

  /// The renamed person, once [status] is [EditPersonStatus.saved].
  final Debtor? savedPerson;

  const EditPersonState({
    required this.nickname,
    this.status = EditPersonStatus.editing,
    this.recordCount,
    this.recurrenceCount,
    this.nicknameTakenBy,
    this.savedPerson,
  });

  /// Before [EditPersonStarted] fills in the person's nickname.
  const EditPersonState.initial()
    : this(nickname: const ValidatableNicknameState(value: ''));

  EditPersonState copyWith({
    ValidatableNicknameState? nickname,
    EditPersonStatus? status,
    int? recordCount,
    int? recurrenceCount,
    Debtor? nicknameTakenBy,
    bool removeNicknameTakenBy = false,
    Debtor? savedPerson,
  }) {
    return EditPersonState(
      nickname: nickname ?? this.nickname,
      status: status ?? this.status,
      recordCount: recordCount ?? this.recordCount,
      recurrenceCount: recurrenceCount ?? this.recurrenceCount,
      nicknameTakenBy: removeNicknameTakenBy
          ? null
          : (nicknameTakenBy ?? this.nicknameTakenBy),
      savedPerson: savedPerson ?? this.savedPerson,
    );
  }

  @override
  List<Object?> get props => [
    nickname,
    status,
    recordCount,
    recurrenceCount,
    nicknameTakenBy,
    savedPerson,
  ];
}
