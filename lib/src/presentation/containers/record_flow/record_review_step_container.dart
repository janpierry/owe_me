import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/review_step/record_review_step_bloc.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_review_step_page.dart';

/// Provides the third step's bloc, built from [setup]. Open it through
/// `RecordFlow`, which also says where the step leads once saved.
class RecordReviewStepContainer extends StatelessWidget {
  final RecordReviewStepSetup setup;
  final RecordReviewStepSaved onSaved;

  const RecordReviewStepContainer({
    super.key,
    required this.setup,
    required this.onSaved,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.instance<RecordReviewStepBloc>(param1: setup)
            ..add(const RecordReviewStepFavoritesRequested()),
      child: RecordReviewStepPage(onSaved: onSaved),
    );
  }
}
