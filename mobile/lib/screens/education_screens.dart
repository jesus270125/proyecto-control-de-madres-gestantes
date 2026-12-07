import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/local_repository.dart';
import '../design.dart';
import '../language.dart';
import '../localized_pickers.dart';
import '../quechua.dart';
import 'support_screens.dart';

class EducationScreen extends StatelessWidget {
  const EducationScreen({super.key, required this.repository});
  final LocalRepository repository;
  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: ScreenList(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Educación'),
          const SizedBox(height: 20),
          topic(context, '52037', 'Alimentación', const NutritionScreen()),
          topic(
            context,
            '268be',
            'Hierro y vacunas',
            const IronVaccinesScreen(),
          ),
          topic(
            context,
            '50914',
            'Cuidados',
            const CareTopicScreen(
              title: 'Cuidados',
              sections: [
                (
                  'Descanso',
                  'Descansa y conversa con tu profesional de salud sobre las actividades adecuadas para ti.',
                ),
                (
                  'Abrígate',
                  'Mantente abrigada y cómoda según el clima de tu comunidad.',
                ),
                (
                  'Higiene y agua',
                  'Lávate las manos con agua y jabón y bebe agua segura.',
                ),
                (
                  'Actividad física suave',
                  'Si tu profesional de salud lo permite, camina y realiza actividad física suave.',
                ),
                (
                  'Evita riesgos',
                  'Evita el alcohol, el tabaco y tomar medicamentos sin indicación profesional.',
                ),
                (
                  'Controles prenatales',
                  'Acude a tus controles y lleva tus resultados y tu carné prenatal.',
                ),
                (
                  'Alimentación',
                  'Procura una alimentación variada y sigue las indicaciones de tu establecimiento de salud.',
                ),
              ],
            ),
          ),
          topic(
            context,
            '3f54b',
            'Preparación para el parto',
            const LearningTopic(
              title: 'Preparación para el parto',
              icon: '3f54b',
              message: 'Prepara tu plan con tu obstetra. Guarda cómo llegar, quién te acompaña y qué documentos llevar.',
              source: 'https://www.gob.pe/33919-recomendaciones-para-una-maternidad-saludable',
            ),
          ),
          topic(
            context,
            '922fa',
            'Lactancia',
            const LearningTopic(
              title: 'Lactancia',
              icon: '922fa',
              message: 'Pide apoyo para iniciar la lactancia y para revisar el agarre de tu bebé. El MINSA recomienda leche materna exclusiva los primeros seis meses.',
              source: 'https://www.gob.pe/25548-claves-para-una-lactancia-materna-exitosa',
            ),
          ),
          topic(
            context,
            '50914',
            'Cuidados después del parto',
            const LearningTopic(
              title: 'Cuidados después del parto',
              icon: '50914',
              message: 'Antes del alta, acuerda tu próximo control. Conoce las señales de alarma después del parto y dónde pedir ayuda.',
              source: 'https://www.gob.pe/40175',
            ),
          ),
          topic(
            context,
            'c4ca9',
            'Señales de alarma',
            DangerSignsScreen(repository: repository),
          ),
        ],
      ),
    ),
  );
  Widget topic(BuildContext context, String icon, String text, Widget page) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: RoundedCard(
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
          child: SizedBox(
            height: 92,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: cream,
                  child: art(icon, size: 36),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AppText(
                    text,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: wine),
              ],
            ),
          ),
        ),
      );
}

class LearningTopic extends StatelessWidget {
  const LearningTopic({
    super.key,
    required this.title,
    required this.icon,
    required this.message,
    required this.source,
  });
  final String title;
  final String icon;
  final String message;
  final String source;

  Future<void> openSource(BuildContext context) async {
    try {
      if (await launchUrl(
        Uri.parse(source),
        mode: LaunchMode.externalApplication,
      ))
        return;
    } catch (_) {}
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: AppText('No se pudo abrir la fuente.')),
      );
  }

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: ScreenList(
        padding: const EdgeInsets.all(16),
        children: [
          SectionTitle(title),
          const SizedBox(height: 16),
          RoundedCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: art(icon, size: 64)),
                const SizedBox(height: 12),
                AppText(message, style: const TextStyle(fontSize: 17)),
                const SizedBox(height: 12),
                PrimaryButton(
                  'Escuchar',
                  secondary: true,
                  icon: const Icon(Icons.volume_up_outlined),
                  onPressed: () => Voice.read(context, [
                    tr(context, title),
                    tr(context, message),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const AppText('Fuente: Ministerio de Salud del Perú.'),
          TextButton(
            onPressed: () => openSource(context),
            child: const AppText('Ver fuente oficial'),
          ),
        ],
      ),
    ),
  );
}

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});
  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  String? lastFood;
  void readFood(String name) {
    setState(() => lastFood = name);
    Voice.readQuechua(context, quechua(name));
  }

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: ScreenList(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Alimentación'),
          const SizedBox(height: 16),
          RoundedCard(
            color: rose,
            child: Row(
              children: [
                art('88b17', size: 23),
                const SizedBox(width: 12),
                Expanded(
                  child: AppText(
                    lastFood == null
                        ? 'Producto en quechua'
                        : quechua(lastFood!),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          group(
            context,
            'Alimentos constructores',
            'Ayudan a formar y mantener los tejidos del cuerpo.',
            [
              ('4d1fe', 'Sangrecita'),
              ('252bc', 'Carne'),
              ('0d770', 'Huevo'),
              ('1cf04', 'Habas'),
              ('c8195', 'Lentejas'),
              ('99f90', 'Frejoles'),
            ],
          ),
          group(
            context,
            'Alimentos reguladores',
            'Incluye frutas y verduras variadas en tus comidas.',
            [
              ('71111', 'Zanahoria'),
              ('a65b2', 'Espinaca'),
              ('4c1d0', 'Tomate'),
              ('cfe01', 'Naranja'),
              ('56a5e', 'Papaya'),
              ('d7c80', 'Zapallo'),
            ],
          ),
          group(
            context,
            'Alimentos energéticos',
            'Complementan tus comidas y aportan energía.',
            [
              ('1ee4d', 'Quinua'),
              ('c9af6', 'Kiwicha'),
              ('31a1d', 'Cañihua'),
              ('1feee', 'Papa'),
              ('438fe', 'Maíz'),
              ('3a5c0', 'Camote'),
            ],
          ),
          PrimaryButton(
            'Arma tu menú →',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MenuScreen()),
            ),
          ),
          const SizedBox(height: 12),
          const AppText(
            'Fuente: contenidos de alimentación para gestantes del MINSA. Consulta recomendaciones personales con tu profesional de salud.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    ),
  );
  Widget group(
    BuildContext context,
    String title,
    String description,
    List<(String, String)> foods,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      RoundedCard(
        color: rose,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            const Icon(Icons.volume_up_outlined, color: wine),
            const SizedBox(width: 8),
            Expanded(
              child: AppText(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ListenButton(title, details: [description]),
          ],
        ),
      ),
      const SizedBox(height: 8),
      AppText(description),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 3,
        mainAxisExtent: 128,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        children: foods
            .map(
              (f) => RoundedCard(
                color: rose,
                borderColor: wine,
                padding: const EdgeInsets.all(4),
                onTap: () => readFood(f.$2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FoodPhoto(f.$1, size: 66),
                    const SizedBox(height: 8),
                    AppText(
                      f.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 16),
    ],
  );
}

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final selected = <String, (String, String)>{
    'Constructores': ('c8195', 'Lentejas'),
    'Reguladores': ('71111', 'Zanahoria'),
    'Energéticos': ('1ee4d', 'Quinua'),
  };
  static const colors = {
    'Constructores': (rose, wine),
    'Reguladores': (Color(0xFFFBF3E5), Color(0xFFD9A441)),
    'Energéticos': (Color(0xFFF3EAE5), Color(0xFF8A5A44)),
  };
  final groups = const {
    'Constructores': [
      ('4d1fe', 'Sangrecita'),
      ('252bc', 'Carne'),
      ('0d770', 'Huevo'),
      ('1cf04', 'Habas'),
      ('c8195', 'Lentejas'),
      ('99f90', 'Frejoles'),
    ],
    'Reguladores': [
      ('71111', 'Zanahoria'),
      ('a65b2', 'Espinaca'),
      ('4c1d0', 'Tomate'),
      ('cfe01', 'Naranja'),
      ('56a5e', 'Papaya'),
      ('d7c80', 'Zapallo'),
    ],
    'Energéticos': [
      ('1ee4d', 'Quinua'),
      ('c9af6', 'Kiwicha'),
      ('31a1d', 'Cañihua'),
      ('1feee', 'Papa'),
      ('438fe', 'Maíz'),
      ('3a5c0', 'Camote'),
    ],
  };
  Future<void> choose(String group) async {
    final choice = await showModalBottomSheet<(String, String)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('Elige $group'),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 3,
                childAspectRatio: .9,
                shrinkWrap: true,
                children: [
                  for (final food in groups[group]!)
                    InkWell(
                      onTap: () => Navigator.pop(context, food),
                      child: Column(
                        children: [
                          FoodPhoto(food.$1, size: 64),
                          const SizedBox(height: 6),
                          AppText(food.$2, textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
    if (choice != null && mounted) setState(() => selected[group] = choice);
  }

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: ScreenList(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Arma tu menú'),
          const SizedBox(height: 12),
          const AppText('Elige un alimento de cada grupo para armar tu plato.'),
          const SizedBox(height: 12),
          Center(child: art('b63f3', size: 120)),
          const SizedBox(height: 12),
          for (final entry in groups.entries) ...[
            RoundedCard(
              color: colors[entry.key]!.$1,
              borderColor: colors[entry.key]!.$2,
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  FoodPhoto(selected[entry.key]!.$1, size: 68),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          entry.key,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        AppText(selected[entry.key]?.$2 ?? 'Elige un alimento'),
                      ],
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: wine,
                    ),
                    onPressed: () => choose(entry.key),
                    child: const AppText('Cambiar'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          LinearProgressIndicator(
            value: selected.length / groups.length,
            color: wine,
            backgroundColor: rose,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 6),
          const AppText(
            '3 de 3 completos',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            'Ver preparación →',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    RecipeScreen(selection: selected.values.toList()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const AppText(
            'Esta actividad es educativa y no sustituye una indicación nutricional personalizada.',
          ),
        ],
      ),
    ),
  );
}

class RecipeScreen extends StatelessWidget {
  const RecipeScreen({super.key, this.selection = const []});
  final List<(String, String)> selection;
  @override
  Widget build(BuildContext context) {
    final ingredients = selection.length == 3
        ? selection
        : const [
            ('c8195', 'Lentejas'),
            ('71111', 'Zanahoria'),
            ('1ee4d', 'Quinua'),
          ];
    final foods = ingredients.map((ingredient) => ingredient.$2).toList();
    final protein = foods[0], vegetable = foods[1], energy = foods[2];
    final fruit = vegetable == 'Naranja' || vegetable == 'Papaya';
    final steps = [
      'Lávate las manos y lava los alimentos con agua segura.',
      protein == 'Carne' || protein == 'Sangrecita' || protein == 'Huevo'
          ? 'Cocina bien la carne, sangrecita o huevo que elegiste hasta que esté completamente cocido.'
          : 'Lava la menestra y hiérvela hasta que esté tierna. Si necesita remojo, hazlo antes de cocinar.',
      fruit
          ? 'Lava y pela la fruta. Sírvela por separado.'
          : 'Lava y cocina la verdura hasta que esté tierna.',
      energy == 'Quinua'
          ? 'Lava bien la quinua y hiérvela hasta que esté cocida.'
          : 'Lava y cocina el alimento energético hasta que esté bien cocido.',
      'Sirve los alimentos preparados y consume agua segura.',
    ];
    return ReadingScaffold(
      appBar: const BrandBar(),
      bottomNavigationBar: const FigNavigation(selected: 0),
      body: SafeArea(
        child: ScreenList(
          padding: const EdgeInsets.all(16),
          children: [
            SectionTitle('Tu menú: ${foods.join(', ')}'),
            const SizedBox(height: 16),
            RoundedCard(
              color: cream,
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      art('15017', size: 148),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          for (final ingredient in ingredients)
                            FoodPhoto(ingredient.$1, size: 60),
                        ],
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => Voice.read(
                      context,
                      steps.map((step) => tr(context, step)).toList(),
                    ),
                    icon: const Icon(Icons.volume_up_outlined),
                    label: const AppText('Escuchar preparación'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: AppText(
                    'Ingredientes',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                ListenButton('Ingredientes', details: foods),
              ],
            ),
            RoundedCard(
              child: Column(
                children: [
                  for (final item in foods)
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.check_circle_outline,
                        color: wine,
                      ),
                      title: AppText(item),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AppText(
              'Preparación',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            for (var i = 0; i < steps.length; i++)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: rose,
                  foregroundColor: wine,
                  child: AppText('${i + 1}'),
                ),
                title: AppText(steps[i]),
              ),
            const AppText(
              'Ajusta las porciones y recomendaciones con tu profesional de salud.',
            ),
          ],
        ),
      ),
    );
  }
}

class CareTopicScreen extends StatelessWidget {
  static const careIcons = {
    'Descanso': 'ebcd0',
    'Abrígate': 'dbc47',
    'Higiene y agua': '47ed1',
    'Actividad física suave': 'b312e',
    'Evita riesgos': '0e2f0',
    'Controles prenatales': 'e4f01',
    'Alimentación': '52037',
  };
  const CareTopicScreen({
    super.key,
    required this.title,
    required this.sections,
  });
  final String title;
  final List<(String, String)> sections;
  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: ScreenList(
        padding: const EdgeInsets.all(16),
        children: [
          SectionTitle(title),
          const SizedBox(height: 16),
          for (final s in sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RoundedCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: cream,
                      child: art(careIcons[s.$1] ?? '50914', size: 25),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: AppText(
                                  s.$1,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              ListenButton(s.$1, details: [s.$2]),
                            ],
                          ),
                          AppText(s.$2, style: const TextStyle(fontSize: 16)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const AppText(
            'Información general. Sigue las indicaciones de tu profesional de salud.',
            style: TextStyle(fontSize: 13),
          ),
        ],
      ),
    ),
  );
}

class IronVaccinesScreen extends StatefulWidget {
  const IronVaccinesScreen({super.key});
  @override
  State<IronVaccinesScreen> createState() => _IronVaccinesScreenState();
}

class _IronVaccinesScreenState extends State<IronVaccinesScreen> {
  bool vaccines = false;

  Future<void> addReminder() async {
    final time = await pickTime(
      context: context,
      initialTime: const TimeOfDay(hour: 20, minute: 0),
      title: 'Recordatorio diario',
    );
    if (time == null || !mounted) return;
    final now = DateTime.now();
    var start = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    if (start.isBefore(now)) {
      start = DateTime(
        now.year,
        now.month,
        now.day + 1,
        time.hour,
        time.minute,
      );
    }
    try {
      await const MethodChannel('rimaykullayki/calendar')
          .invokeMethod<bool>('addEvent', {
            'start': start.millisecondsSinceEpoch,
            'title': tr(context, 'Recordatorio de hierro'),
            'daily': true,
          });
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText(
              'No se pudo abrir el calendario de este teléfono.',
            ),
          ),
        );
    }
  }

  Widget info(String title, String message, {Color color = Colors.white}) =>
      RoundedCard(
        color: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppText(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ListenButton(title, details: [message]),
              ],
            ),
            AppText(message, style: const TextStyle(fontSize: 16)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ScreenList(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionTitle('Hierro y vacunas'),
                const SizedBox(height: 8),
                RoundedCard(
                  color: rose,
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(child: tab('Hierro', false)),
                      Expanded(child: tab('Vacunas', true)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (vaccines) ...[
                  info(
                    'Vacuna contra el tétanos y la difteria (dT)',
                    'Consulta si te corresponde la vacuna contra el tétanos y la difteria.',
                  ),
                  const SizedBox(height: 8),
                  info(
                    'Vacuna contra la tos ferina (dTpa)',
                    'Pregunta por la vacuna que ayuda a proteger a tu bebé de la tos ferina.',
                  ),
                  const SizedBox(height: 8),
                  info(
                    'Vacuna contra la influenza',
                    'Consulta cómo protegerte de la gripe y sus complicaciones.',
                  ),
                ] else ...[
                  info(
                    '¿Para qué sirve?',
                    'El hierro ayuda a prevenir la anemia',
                  ),
                  const SizedBox(height: 8),
                  info(
                    'Cómo tomarlo',
                    'Toma el suplemento indicado por tu profesional de salud. Si tienes molestias, consulta antes de cambiarlo.',
                  ),
                  const SizedBox(height: 8),
                  info(
                    'Alimentos con hierro',
                    'Incluye alimentos con hierro, como sangrecita, carnes y menestras, según las indicaciones de tu profesional.',
                    color: cream,
                  ),
                  const SizedBox(height: 8),
                  RoundedCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppText(
                          'Recordatorio diario',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        PrimaryButton(
                          'Agregar al calendario del teléfono',
                          secondary: true,
                          onPressed: addReminder,
                        ),
                        const SizedBox(height: 8),
                        const AppText(
                          'Guárdalo y confirma la repetición en tu calendario.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              children: [
                const AppText(
                  'La dosis y las fechas las indica tu obstetra',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  vaccines
                      ? 'Registrar en mis controles'
                      : 'Ver alimentos con hierro',
                  onPressed: () {
                    if (vaccines) {
                      navigationTab.value = 1;
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NutritionScreen(),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget tab(String text, bool value) => TextButton(
    style: TextButton.styleFrom(
      backgroundColor: vaccines == value ? wine : rose,
      foregroundColor: vaccines == value ? Colors.white : ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: () {
      Voice.stop();
      setState(() => vaccines = value);
    },
    child: AppText(
      text,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
    ),
  );
}

class DangerSignsScreen extends StatelessWidget {
  const DangerSignsScreen({super.key, required this.repository});
  final LocalRepository repository;

  static const signs = [
    ('1527e', 'Sangrado vaginal'),
    ('60005', 'Dolor de cabeza intenso o persistente'),
    ('be81f', 'Visión borrosa'),
    ('939a9', 'Hinchazón repentina de cara o manos'),
    ('b0ab2', 'Fiebre'),
    ('ee777', 'Pérdida de líquido por la vagina'),
    ('9b8ce', 'Convulsiones o desmayo'),
    ('fbd05', 'Disminución de los movimientos del bebé'),
  ];

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ScreenList(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: SectionTitle('Señales de alarma'),
                ),
                const ColoredBox(
                  color: urgentRed,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: AppText(
                            'Si presentas alguna señal de peligro, acude inmediatamente al establecimiento de salud acompañada.',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final largeText =
                          MediaQuery.textScalerOf(context).scale(14) > 18.2;
                      final width = largeText
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 8) / 2;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final sign in signs)
                            SizedBox(
                              width: width,
                              child: RoundedCard(
                                padding: const EdgeInsets.all(12),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 112,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          art(sign.$1, size: 30),
                                          ListenButton(sign.$2),
                                        ],
                                      ),
                                      AppText(
                                        sign.$2,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: AppText(
                    'Fuente: MINSA, Rotafolio para el cuidado de la gestante.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                PrimaryButton(
                  'Llamar al establecimiento',
                  color: urgentRed,
                  icon: const Icon(Icons.phone_in_talk_outlined),
                  onPressed: () =>
                      dialSetting(context, repository, 'hospital_phone'),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  'Hacer cuestionario de síntomas',
                  onPressed: () {
                    navigationTab.value = 2;
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class FoodPhoto extends StatelessWidget {
  const FoodPhoto(this.id, {super.key, required this.size});
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Image.asset(
      'assets/foods/$id.webp',
      width: size,
      height: size,
      fit: BoxFit.cover,
    ),
  );
}
