import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:owe_me/src/app/app.dart';
import 'package:owe_me/src/app/di/service_locator_setup.dart'
    as service_locator;
import 'package:owe_me/src/app/recurring_records_scheduler.dart';

Future<void> bootstrap() async {
  await initializeIntlLocale();

  // Setup service locator
  service_locator.init();

  runApp(const RecurringRecordsScheduler(child: App()));
}

/// Makes `intl` format dates in pt-BR, the app's only locale.
///
/// `MaterialApp.locale` only translates Flutter's own widgets. A `DateFormat`
/// built without a locale reads [Intl.defaultLocale], so without this it
/// writes English month names (e.g. "12 Jun 2025").
Future<void> initializeIntlLocale() async {
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');
}
