import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_colors.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'OweMe',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: OweMeColors.primaryBlue),
        useMaterial3: true,
      ),
      home: const HomeContainer(),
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
