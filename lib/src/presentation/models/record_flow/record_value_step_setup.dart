import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';

/// Why the record flow's first step ("Valor") was opened, which decides what
/// the user may change there.
enum RecordValueStepMode {
  /// A new record: any type and any person.
  create,

  /// Back from the review of a new record. The type stays a debt or a
  /// payment, because the review it returns to is of one or the other.
  review,

  /// Back from the review of a saved record. The type stays a debt or a
  /// payment as in [review], and the person is fixed: a saved record can't
  /// move to someone else.
  edit;

  /// Whether a debt can become a payment, or the other way round.
  bool get canChangeFamily => this == create;

  /// Whether another person can be chosen, or added.
  bool get canChangePerson => this != edit;
}

/// What the first step starts with. Built by `RecordFlow`.
final class RecordValueStepSetup extends Equatable {
  final RecordValueStepMode mode;
  final RecordKind kind;

  /// The person already chosen: the one whose page or row started the flow,
  /// or the one of the record under review. Required in
  /// [RecordValueStepMode.edit].
  final Debtor? debtor;

  /// The amount under review; a new record starts at zero, never at the
  /// balance: "Tudo" fills that in.
  final Money? amount;

  /// In [RecordValueStepMode.edit], the saved record. [debtor]'s balance
  /// already counts it, so the "Tudo" chip takes it out first.
  final MonetaryRecord? recordToEdit;

  const RecordValueStepSetup({
    this.mode = RecordValueStepMode.create,
    this.kind = RecordKind.initial,
    this.debtor,
    this.amount,
    this.recordToEdit,
  }) : assert(
         mode != RecordValueStepMode.edit || debtor != null,
         'Editing a saved record needs its person.',
       );

  @override
  List<Object?> get props => [mode, kind, debtor, amount, recordToEdit];
}

/// What the first step hands on when the user taps "Continuar": every field
/// is valid.
final class RecordValueStepResult extends Equatable {
  final RecordKind kind;
  final Debtor debtor;
  final Money amount;

  const RecordValueStepResult({
    required this.kind,
    required this.debtor,
    required this.amount,
  });

  @override
  List<Object?> get props => [kind, debtor, amount];
}
