import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/local_repository.dart';
import 'design.dart';
import 'language.dart';
import 'screens/core_screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(GestantesApp(repository: EncryptedLocalRepository()));
}

class GestantesApp extends StatefulWidget {
  const GestantesApp({super.key, required this.repository});
  final LocalRepository repository;

  @override
  State<GestantesApp> createState() => _GestantesAppState();
}

class _GestantesAppState extends State<GestantesApp> {
  final _readingObserver = StopReadingOnNavigation();
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    navigatorObservers: [_readingObserver],
    title: 'Rimaykullayki',
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'Nunito',
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(seedColor: wine, surface: background),
      textTheme: ThemeData.light().textTheme.apply(
        fontFamily: 'Nunito',
        bodyColor: ink,
        displayColor: ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: rose),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: rose),
        ),
      ),
    ),
    builder: (context, child) => ValueListenableBuilder<double>(
      valueListenable: textScale,
      builder: (context, scale, _) {
        final system = MediaQuery.textScalerOf(context);
        return AppLanguage(
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: system.scale(16) == 16 && system.scale(24) == 24
                  ? TextScaler.linear(scale)
                  : system,
            ),
            child: child!,
          ),
        );
      },
    ),
    home: StartScreen(repository: widget.repository),
  );
}
