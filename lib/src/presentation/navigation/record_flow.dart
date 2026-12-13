import 'package:flutter/material.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_description_step_container.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_review_step_container.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_value_step_container.dart';
import 'package:owe_me/src/presentation/containers/set_payment_record/set_payment_record_form_container.dart';
import 'package:owe_me/src/presentation/containers/set_payment_record/set_payment_record_info_review_container.dart';
import 'package:owe_me/src/presentation/models/drafts/owe_record_draft.dart';
import 'package:owe_me/src/presentation/models/drafts/payment_record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_review_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';

/// Opens the record flow ("Nova anotação") and decides where its steps lead.
///
/// Every way into the flow goes through here, so the steps stay plain forms:
/// the first collects the type, the amount and the person, the second the
/// description, the third ("Confira") the date, and saves.
///
/// Saving closes the flow and returns to the screen that opened it, which
/// gets what was saved and shows the confirmation snackbar
/// (`HomeConfirmado`).
abstract final class RecordFlow {
  /// Starts a new record of [kind]. [debtor] comes preselected; pass it when
  /// the flow starts from a person (their Home row or their page).
  ///
  /// Completes with what was saved, once the flow has closed, or with null
  /// when it was left without saving. Payments still end on their own review
  /// until they join this flow (#60), which lands on the person's page when
  /// [fromDebtorPage].
  static Future<RecordFlowResult?> start(
    BuildContext context, {
    Debtor? debtor,
    RecordKind kind = RecordKind.initial,
    bool fromDebtorPage = false,
  }) {
    return _run(
      context,
      (onSaved) => _valueStepRoute(
        RecordValueStepSetup(kind: kind, debtor: debtor),
        onContinue: (context, result) => _continueNewRecord(
          context,
          result,
          fromDebtorPage: fromDebtorPage,
          onSaved: onSaved,
        ),
      ),
    );
  }

  /// Opens a saved debt or credit on the review, to edit it
  /// (`EditarRegistro`). Completes as [start] does.
  static Future<RecordFlowResult?> editOweRecord(
    BuildContext context, {
    required OweRecord record,
    required Debtor debtor,
  }) {
    return _run(
      context,
      (onSaved) => _reviewStepRoute(
        RecordReviewStepSetup(
          debtor: debtor,
          draft: OweRecordDraft.fromEntity(record),
          recordToEdit: record,
        ),
        onSaved: onSaved,
      ),
    );
  }

  /// From the review of a debt: the first step, filled in, to change its
  /// person, type or amount. Completes with them, or with null when left
  /// without continuing. A saved record keeps its person.
  static Future<RecordValueStepResult?> changeOweRecordValue(
    BuildContext context, {
    required RecordReviewStepSetup setup,
  }) {
    return Navigator.of(context).push(
      _valueStepRoute<RecordValueStepResult>(
        RecordValueStepSetup(
          mode: setup.isEditingRecord
              ? RecordValueStepMode.edit
              : RecordValueStepMode.review,
          kind: setup.kind,
          debtor: setup.debtor,
          amount: setup.draft.amount,
        ),
        onContinue: (context, result) => Navigator.of(context).pop(result),
      ),
    );
  }

  /// From the review of a debt: the description step, to change its
  /// description. Completes with the draft holding the new one, or with null
  /// when left without continuing.
  static Future<OweRecordDraft?> changeOweRecordDescription(
    BuildContext context, {
    required RecordReviewStepSetup setup,
  }) {
    return Navigator.of(context).push(
      _descriptionStepRoute<OweRecordDraft>(
        RecordDescriptionStepSetup(
          debtor: setup.debtor,
          draft: setup.draft,
          isEditingRecord: setup.isEditingRecord,
        ),
        onContinue: (context, draft) => Navigator.of(context).pop(draft),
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

  /// Pushes the flow's first route and waits for the flow to close. The
  /// review saves through the `onSaved` it is handed, which closes every step
  /// down to the screen that opened the flow and completes with the result.
  static Future<RecordFlowResult?> _run(
    BuildContext context,
    Route<RecordFlowResult> Function(RecordReviewStepSaved onSaved) firstRoute,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    late final Route<RecordFlowResult> route;
    route = firstRoute((context, result) {
      final navigator = Navigator.of(context);
      // The first route stays under the other steps: the review's rows open
      // the first two steps on top of it and get their answers back.
      navigator.popUntil((other) => other == route || other.isFirst);
      if (route.isCurrent) navigator.pop(result);
    });

    final result = await Navigator.of(context).push(route);
    if (result != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.confirmation)));
    }
    return result;
  }

  static Route<T> _valueStepRoute<T>(
    RecordValueStepSetup setup, {
    required RecordValueStepContinued onContinue,
  }) {
    return MaterialPageRoute<T>(
      builder: (context) =>
          RecordValueStepContainer(setup: setup, onContinue: onContinue),
    );
  }

  static Route<T> _descriptionStepRoute<T>(
    RecordDescriptionStepSetup setup, {
    required RecordDescriptionStepContinued onContinue,
  }) {
    return MaterialPageRoute<T>(
      builder: (context) =>
          RecordDescriptionStepContainer(setup: setup, onContinue: onContinue),
    );
  }

  static Route<T> _reviewStepRoute<T>(
    RecordReviewStepSetup setup, {
    required RecordReviewStepSaved onSaved,
  }) {
    return MaterialPageRoute<T>(
      builder: (context) =>
          RecordReviewStepContainer(setup: setup, onSaved: onSaved),
    );
  }

  static Future<void> _openValueStep(
    BuildContext context,
    RecordValueStepSetup setup, {
    required RecordValueStepContinued onContinue,
  }) {
    return Navigator.of(context)
        .push(_valueStepRoute<void>(setup, onContinue: onContinue));
  }

  /// A debt goes on to the description step, and from there to the review.
  /// A payment goes to the payment form, with the person and the amount
  /// filled in, until it joins this flow (#60).
  static void _continueNewRecord(
    BuildContext context,
    RecordValueStepResult result, {
    required bool fromDebtorPage,
    required RecordReviewStepSaved onSaved,
  }) {
    final navigator = Navigator.of(context);
    final oweType = result.kind.oweType;
    if (oweType == null) {
      navigator.push(
        MaterialPageRoute<void>(
          builder: (context) => SetPaymentRecordFormContainer(
            recordDebtor: result.debtor,
            initialAmount: result.amount,
            fromDebtorPage: fromDebtorPage,
          ),
        ),
      );
      return;
    }

    navigator.push(
      _descriptionStepRoute<void>(
        RecordDescriptionStepSetup(
          debtor: result.debtor,
          draft: OweRecordDraft(oweType: oweType, amount: result.amount),
        ),
        onContinue: (context, draft) => Navigator.of(context).push(
          _reviewStepRoute<void>(
            RecordReviewStepSetup(debtor: result.debtor, draft: draft),
            onSaved: onSaved,
          ),
        ),
      ),
    );
  }

  /// Closes the step and the payment review under it, and opens [review] in
  /// their place, as the review's other pencils do.
  static void _replaceReview(BuildContext context, Widget review) {
    Navigator.of(context)
      ..pop()
      ..pop()
      ..push(MaterialPageRoute(builder: (context) => review));
  }
}
