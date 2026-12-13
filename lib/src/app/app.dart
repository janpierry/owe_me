import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      // Follows the system's light or dark mode; there is no in-app switch.
      themeMode: ThemeMode.system,
      home: const HomeContainer(),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        // The app bars' style, over the whole app: screens without an app
        // bar and the navigation bar at the bottom get readable icons too.
        value: Theme.of(context).appBarTheme.systemOverlayStyle!,
        // Says so when recurring records were created on start or resume
        // (`docs/design/proposta.md` §3.7 C). The screens reload on their
        // own.
        child: GeneratedRecordsListener(
          onGenerated: (count) => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(generatedRecordsMessage(count))),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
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
