import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';

/// Provides the second step's bloc, built from [setup]. Open it through
/// `RecordFlow`, which also says where "Continuar" leads.
class RecordDescriptionStepContainer extends StatelessWidget {
  final RecordDescriptionStepSetup setup;
  final RecordDescriptionStepContinued onContinue;

  const RecordDescriptionStepContainer({
    super.key,
    required this.setup,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.instance<RecordDescriptionStepBloc>(param1: setup)
            ..add(const RecordDescriptionStepFavoritesRequested()),
      child: RecordDescriptionStepPage(onContinue: onContinue),
    );
  }
}
