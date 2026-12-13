part of 'set_payment_record_form_bloc.dart';

class SetPaymentRecordFormState extends Equatable {
  final ValidatableAmountState amount;
  final PaymentMethod paymentMethod;
  final DateTime date;
  final FormStatus status;

  const SetPaymentRecordFormState({
    required this.amount,
    required this.paymentMethod,
    required this.date,
    this.status = FormStatus.initial,
  });

  bool get isValid => amount.isValid;

  PaymentRecordDraft get paymentRecordDraft => PaymentRecordDraft(
    amount: amount.value,
    paymentMethod: paymentMethod,
    date: date,
  );

  /// [initialAmount] is the amount typed in the record flow's first step, for
  /// a new payment; under review, the draft's amount wins.
  factory SetPaymentRecordFormState.initial({
    required PaymentRecordDraft? paymentRecordDraftToReview,
    Money? initialAmount,
  }) {
    final amount =
        paymentRecordDraftToReview?.amount ?? initialAmount ?? Money.zero;
    final failure = RecordAmountRules.validate(amount);
    final amountFieldState = ValidatableAmountState(
      value: amount,
      failure: failure,
      showError: false,
    );

    final paymentMethod =
        paymentRecordDraftToReview?.paymentMethod ?? PaymentMethod.cash;
    final date = paymentRecordDraftToReview?.date ?? DateTime.now();

    return SetPaymentRecordFormState(
      amount: amountFieldState,
      paymentMethod: paymentMethod,
      date: date,
    );
  }

  SetPaymentRecordFormState copyWith({
    ValidatableAmountState? amount,
    PaymentMethod? paymentMethod,
    DateTime? date,
    FormStatus? status,
  }) {
    return SetPaymentRecordFormState(
      amount: amount ?? this.amount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      date: date ?? this.date,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [amount, paymentMethod, date, isValid, status];
}
