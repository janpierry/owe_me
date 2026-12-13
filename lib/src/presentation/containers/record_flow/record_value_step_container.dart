import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';

/// Provides the first step's bloc, built from [setup]. Open it through
/// `RecordFlow`, which also says where "Continuar" leads.
class RecordValueStepContainer extends StatelessWidget {
  final RecordValueStepSetup setup;
  final RecordValueStepContinued onContinue;

  const RecordValueStepContainer({
    super.key,
    required this.setup,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.instance<RecordValueStepBloc>(param1: setup)
            ..add(const RecordValueStepLoadDebtorsRequested()),
      child: RecordValueStepPage(onContinue: onContinue),
    );
  }
}
