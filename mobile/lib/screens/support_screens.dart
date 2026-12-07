import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/local_repository.dart';
import '../design.dart';
import '../language.dart';

Future<void> dial(BuildContext context, String number) async {
  final digits = number.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: AppText('Agrega primero un número de teléfono.')),
    );
    return;
  }
  try {
    if (!await launchUrl(Uri(scheme: 'tel', path: digits)))
      throw StateError('No disponible');
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: AppText('No se pudo abrir el teléfono.')),
      );
  }
}

Future<void> dialSetting(
  BuildContext context,
  LocalRepository repository,
  String key,
) async {
  final number = repository is SettingsRepository
      ? await (repository as SettingsRepository).getSetting(key)
      : null;
  if (!context.mounted) return;
  if (number == null || number.trim().isEmpty) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SupportScreen(repository: repository)),
    );
  } else {
    await dial(context, number);
  }
}

class ContactShortcut extends StatelessWidget {
  const ContactShortcut({
    super.key,
    required this.repository,
    required this.keyName,
    required this.callLabel,
    this.color,
  });
  final LocalRepository repository;
  final String keyName;
  final String callLabel;
  final Color? color;

  Future<String?> _number() async => repository is SettingsRepository
      ? (repository as SettingsRepository).getSetting(keyName)
      : null;

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: _number(),
    builder: (context, snapshot) {
      final number = snapshot.data?.trim() ?? '';
      final callable = number.isNotEmpty;
      return PrimaryButton(
        callable ? callLabel : 'Ver dónde acudir',
        icon: Icon(callable ? Icons.call_outlined : Icons.place_outlined),
        color: color,
        onPressed: callable
            ? () => dial(context, number)
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SupportScreen(
                    repository: repository,
                    showHospitalFirst: true,
                  ),
                ),
              ),
      );
    },
  );
}

const _abancayHospitalPhone = '083321108';
const _abancayHospitalDirectory =
    'https://www.gob.pe/establecimientosdesalud?sheet=21';

class AbancayHospitalCard extends StatelessWidget {
  const AbancayHospitalCard({super.key});

  @override
  Widget build(BuildContext context) => RoundedCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          'Hospital Regional Guillermo Díaz de la Vega',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const AppText('Av. Daniel Alcides Carrión s/n, Abancay'),
        const SizedBox(height: 8),
        PrimaryButton(
          'Llamar a la central',
          secondary: true,
          icon: const Icon(Icons.call_outlined),
          onPressed: () => dial(context, _abancayHospitalPhone),
        ),
        const SizedBox(height: 4),
        ReadAs(
          phrases: [tr(context, 'Central'), _abancayHospitalPhone],
          child: AppText('${tr(context, 'Central')}: (083) 321108'),
        ),
        TextButton(
          onPressed: () async {
            if (!await launchUrl(
                  Uri.parse(_abancayHospitalDirectory),
                  mode: LaunchMode.externalApplication,
                ) &&
                context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: AppText('No se pudo abrir la fuente.')),
              );
            }
          },
          child: const AppText('Ver fuente oficial'),
        ),
      ],
    ),
  );
}

class SupportScreen extends StatefulWidget {
  const SupportScreen({
    super.key,
    required this.repository,
    this.showHospitalFirst = false,
  });
  final bool showHospitalFirst;
  final LocalRepository repository;
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  String hospital = '', agent = '', emergency = '';
  SettingsRepository? get settings => widget.repository is SettingsRepository
      ? widget.repository as SettingsRepository
      : null;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = settings;
    if (r == null) return;
    final a = await r.getSetting('hospital_phone') ?? '';
    final b = await r.getSetting('agent_phone') ?? '';
    final c = await r.getSetting('emergency_phone') ?? '';
    if (mounted)
      setState(() {
        hospital = a;
        agent = b;
        emergency = c;
      });
  }

  Future<void> edit(String key, String title, String old) async {
    final controller = TextEditingController(text: old);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: AppText(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            label: AppText('Número de teléfono'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const AppText('Guardar'),
          ),
        ],
      ),
    );
    if (value != null) {
      await settings?.saveSetting(key, value);
      await load();
    }
  }

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: ScreenList(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Red de apoyo'),
          if (widget.showHospitalFirst) ...[
            const SizedBox(height: 16),
            const AbancayHospitalCard(),
          ],
          const SizedBox(height: 16),
          contact(
            '88e91',
            'Mi establecimiento de salud',
            hospital,
            () => edit(
              'hospital_phone',
              'Teléfono del establecimiento',
              hospital,
            ),
          ),
          contact(
            'b9d93',
            'Mi agente comunitario',
            agent,
            () => edit('agent_phone', 'Teléfono del agente', agent),
          ),
          contact(
            '38e94',
            'Emergencia de mi localidad',
            emergency,
            () => edit(
              'emergency_phone',
              'Número de emergencia local',
              emergency,
            ),
          ),
          const SizedBox(height: 8),
          const AppText(
            'Verifica los números con tu establecimiento de salud. Llamar necesita cobertura telefónica.',
          ),
          const SizedBox(height: 16),
          if (!widget.showHospitalFirst) const AbancayHospitalCard(),
          const SizedBox(height: 16),
          PrimaryButton(
            'Mi plan de parto →',
            secondary: true,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BirthPlanScreen(repository: widget.repository),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => dial(context, '113'),
            child: const AppText(
              'Llamar a la línea 113 de orientación en salud',
            ),
          ),
        ],
      ),
    ),
  );
  Widget contact(String icon, String title, String phone, VoidCallback edit) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: RoundedCard(
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: rose,
                    child: art(icon, size: 34),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AppText(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: edit,
                    icon: const Icon(Icons.edit_outlined, color: wine),
                    tooltip: tr(context, 'Editar número'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppText(phone.isEmpty ? 'Agrega un número de confianza' : phone),
              const SizedBox(height: 8),
              PrimaryButton(
                phone.isEmpty ? 'Agregar número' : 'Llamar',
                onPressed: phone.isEmpty ? edit : () => dial(context, phone),
              ),
            ],
          ),
        ),
      );
}

class BirthPlanScreen extends StatefulWidget {
  const BirthPlanScreen({
    super.key,
    required this.repository,
    this.initialDetail,
  });
  final LocalRepository repository;
  final int? initialDetail;
  @override
  State<BirthPlanScreen> createState() => _BirthPlanScreenState();
}

class _BirthPlanScreenState extends State<BirthPlanScreen> {
  static const items = [
    'DNI',
    'Carné prenatal',
    'Ropa del bebé',
    'Ropa para la madre',
  ];
  static const preferencesList = [
    'Parto vertical',
    'Que me acompañe un familiar',
    'Que me atiendan en quechua',
    'Llevar mi abrigo o ropa tradicional',
  ];
  static const transportation = [
    ('d9a34', 'Ambulancia o movilidad del establecimiento'),
    ('21d49', 'Vehículo de la comunidad'),
    ('409b8', 'Mototaxi o combi'),
    ('26cdc', 'Familiar o vecino'),
  ];
  final fields = {
    for (final key in [
      'place',
      'address',
      'transport',
      'driver',
      'driver_phone',
      'alternative_transport',
      'companion',
      'companion_phone',
      'backup',
      'backup_phone',
      'home_help',
      'home_help_phone',
    ])
      key: TextEditingController(),
  };
  final checked = <String>{};
  final preferences = <String>{};
  bool loaded = false;
  bool saving = false;

  SettingsRepository? get settings => widget.repository is SettingsRepository
      ? widget.repository as SettingsRepository
      : null;
  String value(String key) => fields[key]!.text.trim();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    try {
      final raw = await settings?.getSetting('birth_plan');
      if (raw == null || !mounted) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in fields.entries) {
        entry.value.text = data[entry.key] as String? ?? '';
      }
      checked.addAll(
        (data['items'] as List<dynamic>? ?? []).whereType<String>(),
      );
      preferences.addAll(
        (data['preferences'] as List<dynamic>? ?? []).whereType<String>(),
      );
    } catch (_) {
      if (mounted) feedback('No se pudo abrir el plan.');
    } finally {
      if (mounted) {
        setState(() => loaded = true);
        final detail = widget.initialDetail;
        if (detail != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) openDetail(detail);
          });
        }
      }
    }
  }

  void feedback(String text) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: AppText(text)));

  Future<bool> save() async {
    if (saving) return false;
    setState(() => saving = true);
    try {
      await settings?.saveSetting(
        'birth_plan',
        jsonEncode({
          for (final field in fields.keys) field: value(field),
          'items': checked.toList(),
          'preferences': preferences.toList(),
        }),
      );
      if (mounted) feedback('Plan guardado en este dispositivo.');
      return true;
    } catch (_) {
      if (mounted) feedback('No se pudo guardar el plan.');
      return false;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> openMap() async {
    final facility = value('place');
    if (facility.isEmpty) {
      feedback('Agrega el establecimiento que deseas buscar.');
      return;
    }
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': [
        facility,
        value('address'),
        'Abancay',
      ].where((s) => s.isNotEmpty).join(', '),
    });
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication))
        throw StateError('No disponible');
    } catch (_) {
      if (mounted) feedback('No se pudo abrir el mapa.');
    }
  }

  Future<void> openDetail(int kind) async {
    final title = [
      'Dónde atenderme',
      'Cómo trasladarme',
      'Quién me acompaña',
    ][kind];
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (context, update) => ReadingScaffold(
            appBar: const BrandBar(),
            bottomNavigationBar: const FigNavigation(selected: 0),
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ScreenList(
                      padding: const EdgeInsets.all(16),
                      children: [
                        SectionTitle(title),
                        const SizedBox(height: 16),
                        if (kind == 0) ...[
                          detailCard('25b3d', 'Establecimiento de salud', [
                            field('place', 'Nombre'),
                            field('address', 'Dirección'),
                          ]),
                          const SizedBox(height: 16),
                          RoundedCard(
                            child: Column(
                              children: [
                                art('34109', size: 120),
                                const AppText('Mapa ilustrativo'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          detailCard('73078', 'Casa de espera materna', [
                            const AppText(
                              'Pregunta en el establecimiento si hay un lugar cercano donde esperar el parto.',
                            ),
                          ]),
                        ],
                        if (kind == 1) ...[
                          const AppText(
                            'Transporte principal',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          for (final option in transportation)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: RoundedCard(
                                borderColor: value('transport') == option.$2
                                    ? wine
                                    : rose,
                                color: value('transport') == option.$2
                                    ? rose
                                    : Colors.white,
                                onTap: () => update(
                                  () => fields['transport']!.text = option.$2,
                                ),
                                child: Row(
                                  children: [
                                    art(option.$1, size: 26),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: AppText(
                                        option.$2,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (value('transport') == option.$2)
                                      const Icon(
                                        Icons.check_circle_outline,
                                        color: wine,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          detailCard('6601a', 'Datos del traslado', [
                            field('transport', 'Transporte'),
                            field('driver', 'Nombre del conductor'),
                            field(
                              'driver_phone',
                              'Número de teléfono',
                              phone: true,
                            ),
                            const SizedBox(height: 8),
                            PrimaryButton(
                              'Llamar',
                              secondary: true,
                              onPressed: () =>
                                  dial(context, value('driver_phone')),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          detailCard('21d49', 'Transporte alternativo', [
                            field(
                              'alternative_transport',
                              'Si falla mi primera opción',
                            ),
                          ]),
                        ],
                        if (kind == 2) ...[
                          companionCard(
                            'a2748',
                            'Acompañante principal',
                            'companion',
                            context,
                          ),
                          const SizedBox(height: 16),
                          companionCard(
                            'd66b1',
                            'Segundo acompañante',
                            'backup',
                            context,
                          ),
                          const SizedBox(height: 16),
                          companionCard(
                            '73078',
                            'Quién cuida mi casa o mis hijos',
                            'home_help',
                            context,
                          ),
                          const SizedBox(height: 16),
                          RoundedCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppText(
                                  'Mis preferencias de parto',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const AppText(
                                  'Conversa sobre estas preferencias con tu equipo de salud.',
                                ),
                                for (final item in preferencesList)
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: AppText(item),
                                    value: preferences.contains(item),
                                    onChanged: (enabled) => update(
                                      () => enabled
                                          ? preferences.add(item)
                                          : preferences.remove(item),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (kind == 0) ...[
                          Row(
                            children: [
                              Expanded(
                                child: PrimaryButton(
                                  'Cómo llegar',
                                  onPressed: openMap,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: PrimaryButton(
                                  'Llamar',
                                  secondary: true,
                                  onPressed: () => callSaved('hospital_phone'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        PrimaryButton(
                          'Guardar',
                          secondary: kind == 0,
                          onPressed: () async {
                            if (await save() && context.mounted)
                              Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> callSaved(String key) =>
      dialSetting(context, widget.repository, key);

  Widget field(String key, String label, {bool phone = false}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: TextField(
      controller: fields[key],
      keyboardType: phone ? TextInputType.phone : TextInputType.text,
      decoration: InputDecoration(label: AppText(label)),
    ),
  );

  Widget detailCard(String illustration, String title, List<Widget> children) =>
      RoundedCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                art(illustration, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: AppText(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                ListenButton(title),
              ],
            ),
            ...children,
          ],
        ),
      );

  Widget companionCard(
    String illustration,
    String title,
    String name,
    BuildContext context,
  ) => detailCard(illustration, title, [
    field(name, 'Nombre'),
    field('${name}_phone', 'Número de teléfono', phone: true),
    const SizedBox(height: 8),
    PrimaryButton(
      'Llamar',
      secondary: true,
      onPressed: () => dial(context, value('${name}_phone')),
    ),
  ]);

  Widget planLink(
    String illustration,
    String title,
    String field,
    int detail,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: RoundedCard(
      onTap: () => openDetail(detail),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: rose,
              child: art(illustration, size: 28),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  AppText(
                    value(field).isEmpty ? 'Pendiente' : 'Completado',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  AppText(
                    value(field).isEmpty ? 'Toca para completar' : value(field),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (detail == 1 &&
                      value('alternative_transport').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    const AppText(
                      'Transporte alternativo',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    AppText(value('alternative_transport')),
                  ],
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, color: wine, size: 19),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 0),
    body: SafeArea(
      child: !loaded
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ScreenList(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const SectionTitle('Plan de parto y emergencia'),
                      const SizedBox(height: 16),
                      const AppText(
                        'Completa tu plan con tu obstetra y la persona que te acompaña.',
                      ),
                      const SizedBox(height: 12),
                      planLink('3f54b', 'Dónde atenderme', 'place', 0),
                      planLink('0980b', 'Cómo trasladarme', 'transport', 1),
                      planLink('7221a', 'Quién me acompaña', 'companion', 2),
                      const AbancayHospitalCard(),
                      const SizedBox(height: 12),
                      RoundedCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText(
                              'Qué llevar',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            for (final item in items)
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: AppText(item),
                                value: checked.contains(item),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                onChanged: saving
                                    ? null
                                    : (enabled) async {
                                        setState(
                                          () => enabled == true
                                              ? checked.add(item)
                                              : checked.remove(item),
                                        );
                                        await save();
                                      },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: PrimaryButton(
                    'Emergencia',
                    color: urgentRed,
                    icon: const Icon(Icons.phone_in_talk_outlined),
                    onPressed: () => callSaved('emergency_phone'),
                  ),
                ),
              ],
            ),
    ),
  );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.repository,
    this.embedded = false,
  });
  final LocalRepository repository;
  final bool embedded;

  void _saveTextScale(double value) {
    textScale.value = value;
    final settings = repository;
    if (settings is SettingsRepository) {
      (settings as SettingsRepository).saveSetting('text_scale', '$value');
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = ScreenList(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionTitle('Configuración'),
        const SizedBox(height: 16),
        RoundedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText(
                'Tamaño de letra',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              ValueListenableBuilder<double>(
                valueListenable: textScale,
                builder: (context, scale, _) => Row(
                  children: [
                    IconButton.outlined(
                      tooltip: inQuechua(context)
                          ? 'Qillqata uchuychay'
                          : 'Reducir letra',
                      icon: const Icon(Icons.remove),
                      onPressed: scale <= minTextScale
                          ? null
                          : () =>
                                _saveTextScale(((scale * 10).round() - 1) / 10),
                    ),
                    Expanded(
                      child: Slider(
                        value: scale,
                        min: minTextScale,
                        max: maxTextScale,
                        divisions: 4,
                        label: '${(scale * 100).round()}%',
                        semanticFormatterCallback: (value) =>
                            '${(value * 100).round()}%',
                        onChanged: (value) => textScale.value = value,
                        onChangeEnd: _saveTextScale,
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: inQuechua(context)
                          ? 'Qillqata hatunyachiy'
                          : 'Aumentar letra',
                      icon: const Icon(Icons.add),
                      onPressed: scale >= maxTextScale
                          ? null
                          : () =>
                                _saveTextScale(((scale * 10).round() + 1) / 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RoundedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText(
                'Volumen',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              ValueListenableBuilder<double>(
                valueListenable: voiceVolume,
                builder: (context, value, _) => Row(
                  children: [
                    const Icon(Icons.volume_down_outlined),
                    Expanded(
                      child: Slider(
                        value: value,
                        min: 0,
                        max: 1,
                        onChanged: (v) => voiceVolume.value = v,
                        onChangeEnd: (v) {
                          final r = repository;
                          if (r is SettingsRepository)
                            (r as SettingsRepository).saveSetting(
                              'voice_volume',
                              '$v',
                            );
                        },
                      ),
                    ),
                    const Icon(Icons.volume_up_outlined),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const RoundedCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: AppText('Tus datos y tu privacidad'),
            subtitle: AppText(
              'Tus datos se guardan cifrados en este teléfono. Si descargas o compartes el carné, el PDF puede quedar fuera de Wawayki.',
            ),
            trailing: Icon(Icons.offline_bolt_outlined, color: wine),
          ),
        ),
        const SizedBox(height: 16),
        RoundedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppText(
                'Idioma',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      'Quechua',
                      secondary: !inQuechua(context),
                      onPressed: () {
                        Voice.stop();
                        setLanguage(repository, true);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PrimaryButton(
                      'Español',
                      secondary: inQuechua(context),
                      onPressed: () {
                        Voice.stop();
                        setLanguage(repository, false);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          'Ayuda',
          secondary: true,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HelpScreen(repository: repository),
            ),
          ),
        ),
      ],
    );
    return embedded
        ? body
        : ReadingScaffold(
            appBar: const BrandBar(),
            bottomNavigationBar: const FigNavigation(selected: 0),
            body: SafeArea(child: body),
          );
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, required this.repository});
  final LocalRepository repository;
  static const topics = [
    (
      'd39c8',
      'Cómo usar la app',
      'Registra tus datos, agrega tus controles y configura tu red de apoyo.',
    ),
    (
      '73d4a',
      'Si tienes alguna duda',
      'Acude a tu establecimiento o llama al 113 para orientación en salud.',
    ),
    (
      'b9568',
      'Contactos importantes',
      'Guarda el número de tu establecimiento y de tu agente comunitario.',
    ),
  ];

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 3),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ScreenList(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionTitle('Ayuda'),
                const SizedBox(height: 16),
                for (var index = 0; index < topics.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: helpCard(context, index),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(
              'Escuchar ayuda',
              icon: art('5e358', size: 24),
              onPressed: () => Voice.read(
                context,
                topics
                    .expand(
                      (topic) => [tr(context, topic.$2), tr(context, topic.$3)],
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget helpCard(BuildContext context, int index) {
    final (illustration, title, text) = topics[index];
    return RoundedCard(
      onTap: index == 2
          ? () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SupportScreen(repository: repository),
              ),
            )
          : () => Voice.read(context, [tr(context, title), tr(context, text)]),
      child: Row(
        children: [
          Column(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: wine,
                foregroundColor: Colors.white,
                child: AppText('${index + 1}'),
              ),
              const SizedBox(height: 8),
              CircleAvatar(
                radius: 36,
                backgroundColor: cream,
                child: art(illustration, size: 48),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 6),
                AppText(text),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
