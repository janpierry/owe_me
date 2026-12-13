import 'package:flutter/material.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_description_step_container.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_review_step_container.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_value_step_container.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_review_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';

/// Opens the record flow ("Nova anotação") and decides where its steps lead.
///
/// Every way into the flow goes through here, so the steps stay plain forms:
/// the first collects the type, the amount and the person, the second the
/// description, the third ("Confira") the date, and saves. A payment skips
/// the description: its review also asks how it was paid.
///
/// Saving closes the flow and returns to the screen that opened it, which
/// gets what was saved and shows the confirmation snackbar
/// (`HomeConfirmado`).
abstract final class RecordFlow {
  /// Starts a new record of [kind]. [debtor] comes preselected; pass it when
  /// the flow starts from a person (their Home row or their page).
  ///
  /// Completes with what was saved, once the flow has closed, or with null
  /// when it was left without saving.
  static Future<RecordFlowResult?> start(
    BuildContext context, {
    Debtor? debtor,
    RecordKind kind = RecordKind.initial,
  }) {
    return _run(
      context,
      (onSaved) => _valueStepRoute(
        RecordValueStepSetup(kind: kind, debtor: debtor),
        onContinue: (context, result) =>
            _continueNewRecord(context, result, onSaved: onSaved),
      ),
    );
  }

  /// Opens a saved debt, credit or payment on the review, to edit it
  /// (`EditarRegistro`). Completes as [start] does.
  ///
  /// A record a recurrence created comes with it ([sourceRecurrence]): the
  /// review says the edit changes this record only (`EditarOcorrencia`).
  static Future<RecordFlowResult?> editRecord(
    BuildContext context, {
    required MonetaryRecord record,
    required Debtor debtor,
    RecurringOweRecord? sourceRecurrence,
  }) {
    return _run(
      context,
      (onSaved) => _reviewStepRoute(
        RecordReviewStepSetup(
          debtor: debtor,
          draft: RecordDraft.fromEntity(record),
          recordToEdit: record,
          sourceRecurrence: sourceRecurrence,
        ),
        onSaved: onSaved,
      ),
    );
  }

  /// From the review: the first step, filled in, to change the person, the
  /// type or the amount. The type stays a debt or a payment, as the review
  /// was. Completes with them, or with null when left without continuing. A
  /// saved record keeps its person.
  static Future<RecordValueStepResult?> changeRecordValue(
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
          recordToEdit: setup.recordToEdit,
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
    required Debtor debtor,
    required OweRecordDraft draft,
    required bool isEditingRecord,
  }) {
    return Navigator.of(context).push(
      _descriptionStepRoute<OweRecordDraft>(
        RecordDescriptionStepSetup(
          debtor: debtor,
          draft: draft,
          isEditingRecord: isEditingRecord,
        ),
        onContinue: (context, draft) => Navigator.of(context).pop(draft),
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

  /// A debt goes on to the description step, and from there to the review.
  /// A payment goes straight to the review (`AnotarResumoPagou`).
  static void _continueNewRecord(
    BuildContext context,
    RecordValueStepResult result, {
    required RecordReviewStepSaved onSaved,
  }) {
    final navigator = Navigator.of(context);
    final oweType = result.kind.oweType;
    if (oweType == null) {
      navigator.push(
        _reviewStepRoute<void>(
          RecordReviewStepSetup(
            debtor: result.debtor,
            draft: PaymentRecordDraft(amount: result.amount),
          ),
          onSaved: onSaved,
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
}
