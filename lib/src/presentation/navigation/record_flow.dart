import 'package:flutter/material.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_value_step_container.dart';
import 'package:owe_me/src/presentation/containers/set_owe_record/set_owe_record_description_step_container.dart';
import 'package:owe_me/src/presentation/containers/set_owe_record/set_owe_record_info_review_container.dart';
import 'package:owe_me/src/presentation/containers/set_payment_record/set_payment_record_form_container.dart';
import 'package:owe_me/src/presentation/containers/set_payment_record/set_payment_record_info_review_container.dart';
import 'package:owe_me/src/presentation/models/drafts/owe_record_draft.dart';
import 'package:owe_me/src/presentation/models/drafts/payment_record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';

/// Opens the record flow ("Nova anotação") and decides where its first step
/// leads.
///
/// Every way into the flow goes through here, so the first step stays a plain
/// form: it collects the type, the amount and the person, and the caller picks
/// the next page.
abstract final class RecordFlow {
  /// Starts a new record of [kind]. [debtor] comes preselected; pass it when
  /// the flow starts from a person (their Home row or their page). Saving
  /// returns to the person's page when [fromDebtorPage].
  static Future<void> start(
    BuildContext context, {
    Debtor? debtor,
    RecordKind kind = RecordKind.initial,
    bool fromDebtorPage = false,
  }) {
    return _openValueStep(
      context,
      RecordValueStepSetup(kind: kind, debtor: debtor),
      onContinue: (context, result) =>
          _continueNewRecord(context, result, fromDebtorPage: fromDebtorPage),
    );
  }

  /// From the review of a debt: changes its person, type or amount, then
  /// returns to an updated review. A saved record ([recordToEdit]) keeps its
  /// person.
  static Future<void> changeOweRecordValue(
    BuildContext context, {
    required OweRecordDraft draft,
    required Debtor debtor,
    required OweRecord? recordToEdit,
    required bool fromDebtorPage,
  }) {
    return _openValueStep(
      context,
      RecordValueStepSetup(
        mode: recordToEdit == null
            ? RecordValueStepMode.review
            : RecordValueStepMode.edit,
        kind: RecordKind.fromOweType(draft.oweType),
        debtor: debtor,
        amount: draft.amount,
      ),
      onContinue: (context, result) => _replaceReview(
        context,
        SetOweRecordInfoReviewContainer(
          oweRecordDraft: draft.copyWith(
            amount: result.amount,
            oweType: result.kind.oweType,
          ),
          recordDebtor: result.debtor,
          oweRecordToEdit: recordToEdit,
          fromDebtorPage: fromDebtorPage,
        ),
      ),
    );
  }

  /// From the review of a new payment: changes its person or amount, then
  /// returns to an updated review.
  static Future<void> changePaymentRecordValue(
    BuildContext context, {
    required PaymentRecordDraft draft,
    required Debtor debtor,
    required bool fromDebtorPage,
  }) {
    return _openValueStep(
      context,
      RecordValueStepSetup(
        mode: RecordValueStepMode.review,
        kind: RecordKind.theyPaidMe,
        debtor: debtor,
        amount: draft.amount,
      ),
      onContinue: (context, result) => _replaceReview(
        context,
        SetPaymentRecordInfoReviewContainer(
          paymentRecordDraft: draft.copyWith(amount: result.amount),
          recordDebtor: result.debtor,
          paymentRecordToEdit: null,
          fromDebtorPage: fromDebtorPage,
        ),
      ),
    );
  }

  static Future<void> _openValueStep(
    BuildContext context,
    RecordValueStepSetup setup, {
    required RecordValueStepContinued onContinue,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            RecordValueStepContainer(setup: setup, onContinue: onContinue),
      ),
    );
  }

  /// A debt goes on to the description step. A payment goes to the payment
  /// form, with the person and the amount filled in, until it joins this
  /// flow (#60).
  static void _continueNewRecord(
    BuildContext context,
    RecordValueStepResult result, {
    required bool fromDebtorPage,
  }) {
    final oweType = result.kind.oweType;
    final Widget nextPage = oweType == null
        ? SetPaymentRecordFormContainer(
            recordDebtor: result.debtor,
            initialAmount: result.amount,
            fromDebtorPage: fromDebtorPage,
          )
        : SetOweRecordDescriptionStepContainer(
            oweRecordDraft: OweRecordDraft(
              oweType: oweType,
              amount: result.amount,
            ),
            recordDebtor: result.debtor,
            oweRecordToEdit: null,
            isReviewing: false,
            fromDebtorPage: fromDebtorPage,
          );
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (context) => nextPage));
  }

  /// Closes the first step and the review under it, and opens [review] in
  /// their place, as the review's other pencils do.
  static void _replaceReview(BuildContext context, Widget review) {
    Navigator.of(context)
      ..pop()
      ..pop()
      ..push(MaterialPageRoute(builder: (context) => review));
  }
}
