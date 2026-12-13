import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/presentation/navigation/app_route_observer.dart';
import 'package:owe_me/src/presentation/widgets/shared/generated_records_listener.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'OweMe',
      theme: OweMeTheme.light,
      darkTheme: OweMeTheme.dark,
      // Light only until dark mode is done (#66).
      themeMode: ThemeMode.light,
      home: const HomeContainer(),
      // Says so when recurring records were created on start or resume
      // (`docs/design/proposta.md` §3.7 C). The screens reload on their own.
      builder: (context, child) => GeneratedRecordsListener(
        onGenerated: (count) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(generatedRecordsMessage(count)))),
        child: child ?? const SizedBox.shrink(),
      ),
      // Lets Home reload when the user comes back to it.
      navigatorObservers: [appRouteObserver],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
    );
  }
}
