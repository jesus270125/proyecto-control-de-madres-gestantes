import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:control_gestantes/data/local_repository.dart';
import 'package:control_gestantes/main.dart';
import 'package:control_gestantes/screens/prenatal_screens.dart';
import 'package:control_gestantes/screens/core_screens.dart';
import 'package:control_gestantes/screens/support_screens.dart';
import 'package:control_gestantes/design.dart';
import 'package:control_gestantes/language.dart';
import 'package:control_gestantes/quechua.dart';
import 'package:control_gestantes/screens/appointment.dart';

class FakeRepository implements LocalRepository, SettingsRepository {
  Profile? profile;
  final controls = <PrenatalControl>[];
  final settings = <String, String>{};
  @override
  Future<String?> getSetting(String key) async => settings[key];
  @override
  Future<void> saveSetting(String key, String value) async {
    settings[key] = value;
  }

  @override
  Future<Profile?> getProfile() async => profile;
  @override
  Future<void> saveProfile(Profile value) async {
    profile = value;
  }

  @override
  Future<List<PrenatalControl>> getControls() async => List.of(controls);
  @override
  Future<void> addControl(PrenatalControl control) async {
    controls.add(control);
  }
}

void main() {
  testWidgets('el tamaño de letra cambia, se combina con Android y se guarda', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() => textScale.value = 1);
    final repo = FakeRepository()
      ..profile = const Profile(
        name: 'María',
        community: 'Abancay',
        registrant: 'Yo',
        age: 26,
      );
    Future<void> openApp() async {
      await tester.pumpWidget(GestantesApp(repository: repo));
      await tester.pumpAndSettle();
    }

    double renderedSize(String label) {
      final text = tester.widget<RichText>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      );
      return text.textScaler.scale(text.text.style!.fontSize!);
    }

    await openApp();
    final originalHeading = renderedSize('Hola, María');
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    final originalSize = renderedSize('Tamaño de letra');
    expect(originalSize, closeTo(18 * 1.5, .001));

    await tester.tap(find.byTooltip('Aumentar letra'));
    await tester.pumpAndSettle();
    expect(renderedSize('Tamaño de letra'), closeTo(originalSize * 1.1, .001));
    await tester.tap(find.byTooltip('Reducir letra'));
    await tester.pumpAndSettle();
    expect(renderedSize('Tamaño de letra'), closeTo(originalSize, .001));

    final slider = tester.getRect(find.byType(Slider).first);
    await tester.tapAt(slider.centerRight - const Offset(14, 0));
    await tester.pumpAndSettle();
    expect(double.parse(repo.settings['text_scale']!), closeTo(1.3, .001));
    expect(renderedSize('Tamaño de letra'), closeTo(originalSize * 1.3, .001));

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(renderedSize('Hola, María'), closeTo(originalHeading * 1.3, .001));
    await tester.pumpWidget(const SizedBox.shrink());
    textScale.value = 1;
    await openApp();
    expect(renderedSize('Hola, María'), closeTo(originalHeading * 1.3, .001));
  });

  test('la cita distingue una fecha pasada de un control realizado', () {
    final now = DateTime(2026, 12, 7, 10);
    final date = DateTime(2026, 12, 6, 8);
    expect(appointmentStatus(date, [], now), AppointmentStatus.past);
    expect(
      appointmentStatus(now.add(const Duration(hours: 1)), [], now),
      AppointmentStatus.scheduled,
    );
    final control = PrenatalControl(
      date: DateTime(2026, 12, 6),
      weight: 60,
      systolic: 110,
      diastolic: 70,
      hemoglobin: 12,
    );
    expect(appointmentStatus(date, [control], now), AppointmentStatus.recorded);
  });

  testWidgets('la vista previa comparte únicamente los registros elegidos', (
    tester,
  ) async {
    List<PrenatalControl>? exported;
    final controls = [
      for (var day = 1; day < 5; day++)
        PrenatalControl(
          date: DateTime(2026, 12, day),
          weight: 60,
          systolic: 110,
          diastolic: 70,
          hemoglobin: 12,
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: CardSharePreview(
          controls: controls,
          onShare: (_, entries) async => exported = entries,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('02/12/2026 – 04/12/2026'), findsOneWidget);
    await tester.tap(find.text('Compartir PDF'));
    await tester.pumpAndSettle();
    expect(exported!.map((entry) => entry.date.day), [4, 3, 2]);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir PDF'));
    await tester.pumpAndSettle();
    expect(exported!.map((entry) => entry.date.day), [4, 3, 2, 1]);
  });

  testWidgets(
    'Inicio da acceso al plan y la flecha vuelve a la pantalla de origen',
    (tester) async {
      final repo = FakeRepository()
        ..profile = const Profile(
          name: 'María',
          community: 'Abancay',
          registrant: 'Yo',
          age: 26,
        );
      await tester.pumpWidget(GestantesApp(repository: repo));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Mi plan de parto'));
      await tester.tap(find.text('Mi plan de parto'));
      await tester.pumpAndSettle();
      expect(find.byType(BirthPlanScreen), findsOneWidget);
      await tester.tap(find.text('Cómo trasladarme'));
      await tester.pumpAndSettle();
      expect(find.text('Transporte principal'), findsOneWidget);
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Hola, María'), findsOneWidget);
    },
  );

  testWidgets('el idioma guardado se aplica al iniciar', (tester) async {
    addTearDown(() => useQuechua.value = false);
    final repo = FakeRepository()..settings['language'] = 'qve';
    await tester.pumpWidget(GestantesApp(repository: repo));
    await tester.pumpAndSettle();
    expect(find.text('Allin hamusqayki'), findsOneWidget);
    await tester.tap(find.text('Kastilla simi'));
    await tester.pumpAndSettle();
    expect(repo.settings['language'], 'es');
    expect(find.text('Bienvenida'), findsOneWidget);
  });

  testWidgets('la barra lee también el texto debajo del área visible', (
    tester,
  ) async {
    final read = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('flutter_tts');
    const audio = MethodChannel('rimaykullayki/quechua');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'speak') {
        final args = call.arguments;
        read.add(args is String ? args : args['text'] as String);
      }
      return 1;
    });
    messenger.setMockMethodCallHandler(audio, (call) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    addTearDown(() => messenger.setMockMethodCallHandler(audio, null));
    await tester.pumpWidget(
      const MaterialApp(
        home: ReadingScaffold(
          appBar: BrandBar(),
          body: ScreenList(
            children: [
              AppText('Primera sección'),
              SizedBox(height: 800),
              AppText('Última sección'),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Leer pantalla'));
    await tester.pumpAndSettle();
    expect(read, ['Primera sección', 'Última sección']);
  });

  test('cada texto traducido tiene su audio incluido', () async {
    for (final text in quechuaCatalog.values.toSet()) {
      final id = quechuaAudioKey(text)!;
      final asset = await rootBundle.load('assets/quechua/$id.mp3');
      expect(asset.lengthInBytes, greaterThan(500), reason: text);
    }
  });

  testWidgets('una señal comunicada lleva a una recomendación de atención', (
    tester,
  ) async {
    final repo = FakeRepository();
    await tester.pumpWidget(MaterialApp(home: AlertScreen(repository: repo)));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      final answer = find.text(i == 2 ? 'Sí' : 'No');
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      await tester.tap(answer);
      await tester.pumpAndSettle();
      if (i == 2) {
        expect(
          find.text('Señal de alarma: busca atención ahora.'),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Qué hacer'));
        await tester.tap(find.text('Qué hacer'));
        await tester.pumpAndSettle();
        expect(find.text('Busca atención inmediatamente'), findsOneWidget);
        await tester.tap(find.byTooltip('Volver'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(i == 5 ? 'Ver resultado' : 'Siguiente →'));
      await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(
      find.text('Qué hacer'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(AlertResultScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('Señal de alarma'), findsOneWidget);
    await tester.tap(find.text('Qué hacer'));
    await tester.pumpAndSettle();
    expect(find.text('Busca atención inmediatamente'), findsOneWidget);
  });
  testWidgets('la fecha probable se calcula desde la última regla', (
    tester,
  ) async {
    final repo = FakeRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          repository: repo,
          initial: Profile(
            name: 'Prueba',
            community: 'Abancay',
            registrant: 'Yo',
            age: 24,
            lastPeriod: DateTime(2026, 1, 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Fecha probable de parto'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('08/10/2026'), findsOneWidget);
  });
  testWidgets(
    'perfil y control se guardan y muestran mediante el repositorio',
    (tester) async {
      final repo = FakeRepository();
      await tester.pumpWidget(GestantesApp(repository: repo));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Empezar →'));
      await tester.tap(find.text('Empezar →'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre'),
        'Persona de prueba',
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'Edad'), '24');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Comunidad'),
        'Abancay',
      );
      await tester.ensureVisible(find.text('Guardar'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Hola, Persona'), findsOneWidget);
      await tester.ensureVisible(find.text('Mis controles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mis controles'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Registrar control'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ControlsScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar control'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Peso (kg)'),
        '60,5',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Sistólica'),
        '110',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Diastólica'),
        '70',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hemoglobina (g/dL)'),
        '12,5',
      );
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Guardar'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ControlFormScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(repo.controls.single.weight, 60.5);
      expect(find.textContaining('110/70'), findsOneWidget);
    },
  );
}
