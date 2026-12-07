import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:control_gestantes/data/local_repository.dart';
import 'package:control_gestantes/language.dart';
import 'package:control_gestantes/main.dart';
import 'package:control_gestantes/screens/core_screens.dart';
import 'package:control_gestantes/screens/education_screens.dart';
import 'package:control_gestantes/screens/prenatal_screens.dart';
import 'package:control_gestantes/screens/support_screens.dart';

import 'flows_test.dart' show FakeRepository;

void main() {
  testWidgets('pantallas de 360 por 800 en español y quechua', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => useQuechua.value = false);
    await tester.runAsync(() async {
      final font = FontLoader('Nunito')
        ..addFont(rootBundle.load('assets/fonts/Nunito.ttf'));
      await font.load();
    });
    final repo = FakeRepository();
    repo.profile = Profile(
      name: 'María',
      community: 'Abancay',
      registrant: 'Yo',
      age: 26,
      lastPeriod: DateTime.now().subtract(const Duration(days: 126)),
    );
    repo.controls.add(
      PrenatalControl(
        date: DateTime.now().subtract(const Duration(days: 8)),
        weight: 60,
        systolic: 115,
        diastolic: 72,
        hemoglobin: 12.5,
      ),
    );
    repo.settings['next_control'] = DateTime.now()
        .add(const Duration(days: 5))
        .toIso8601String();
    await tester.pumpWidget(GestantesApp(repository: repo));
    await tester.pumpAndSettle();
    final base = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final screens = <String, Widget Function()>{
      '01-bienvenida': () => WelcomeScreen(repository: repo),
      '02-mis-datos': () =>
          ProfileScreen(repository: repo, initial: repo.profile),
      '03-inicio': () => HomeShell(repository: repo, initial: repo.profile!),
      '04-controles': () => ControlsScreen(repository: repo),
      '05-registro': () => ControlFormScreen(repository: repo),
      '06-carne': () => PrenatalCardScreen(controls: repo.controls),
      '07-encuesta': () => AlertScreen(repository: repo),
      '08-resultados': () => AlertResultScreen(
        questions: const ['¿Tienes sangrado vaginal?', '¿Tienes fiebre?'],
        answers: const [true, false],
        repository: repo,
      ),
      '09-orientacion': () =>
          AlertGuidanceScreen(hasDanger: false, repository: repo),
      '10-alarma': () => AlertGuidanceScreen(hasDanger: true, repository: repo),
      '11-educacion': () => EducationScreen(repository: repo),
      '12-alimentacion': () => const NutritionScreen(),
      '13-menu': () => const MenuScreen(),
      '14-preparacion': () => const RecipeScreen(),
      '15-hierro': () => const IronVaccinesScreen(),
      '16-senales': () => DangerSignsScreen(repository: repo),
      '17-apoyo': () => SupportScreen(repository: repo),
      '18-plan': () => BirthPlanScreen(repository: repo),
      '19-establecimiento': () =>
          BirthPlanScreen(repository: repo, initialDetail: 0),
      '20-transporte': () =>
          BirthPlanScreen(repository: repo, initialDetail: 1),
      '21-acompanante': () =>
          BirthPlanScreen(repository: repo, initialDetail: 2),
      '22-ajustes': () => SettingsScreen(repository: repo),
      '23-ayuda': () => HelpScreen(repository: repo),
    };
    final problems = <String>[];
    for (final (language, scale) in [
      ('es', 1.0),
      ('qve', 1.0),
      ('es', 2.0),
      ('qve', 2.0),
    ]) {
      useQuechua.value = language == 'qve';
      for (final entry in screens.entries) {
        if (scale > 1 &&
            !const {
              '03-inicio',
              '04-controles',
              '06-carne',
              '07-encuesta',
              '08-resultados',
              '10-alarma',
              '16-senales',
              '18-plan',
              '22-ajustes',
            }.contains(entry.key)) {
          continue;
        }
        final frame = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: base.theme,
              locale: base.locale,
              supportedLocales: base.supportedLocales,
              localizationsDelegates: base.localizationsDelegates,
              builder: (context, child) => AppLanguage(
                child: MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
              ),
              home: entry.value(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final exception = tester.takeException();
        if (exception != null) {
          problems.add('$language / escala $scale / ${entry.key}: $exception');
          continue;
        }
        if (language == 'es' &&
            scale == 1 &&
            const bool.fromEnvironment('EXPORT_LAYOUT')) {
          final boundary =
              frame.currentContext!.findRenderObject() as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final screenshot = await boundary.toImage();
            final png = await screenshot.toByteData(
              format: ui.ImageByteFormat.png,
            );
            screenshot.dispose();
            final path = File('build/revision-figma/${entry.key}.png');
            await path.parent.create(recursive: true);
            await path.writeAsBytes(png!.buffer.asUint8List());
          });
        }
      }
    }
    expect(problems, isEmpty);
  });
}
