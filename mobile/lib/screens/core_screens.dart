import 'package:flutter/material.dart';

import '../data/local_repository.dart';
import '../design.dart';
import '../language.dart';
import '../localized_pickers.dart';
import 'prenatal_screens.dart';
import 'education_screens.dart';
import 'support_screens.dart';

String dateLabel(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key, required this.repository});
  final LocalRepository repository;
  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  late Future<Profile?> _profile;
  @override
  void initState() {
    super.initState();
    _profile = loadProfile();
    _loadPreferences();
  }

  Future<Profile?> loadProfile() async {
    await loadLanguage(widget.repository);
    return widget.repository.getProfile();
  }

  Future<void> _loadPreferences() async {
    final repo = widget.repository;
    if (repo is! SettingsRepository) return;
    try {
      final settings = repo as SettingsRepository;
      final scale = double.tryParse(
        await settings.getSetting('text_scale') ?? '',
      );
      final volume = double.tryParse(
        await settings.getSetting('voice_volume') ?? '',
      );
      if (scale != null && scale >= .9 && scale <= 1.3) textScale.value = scale;
      if (volume != null && volume >= 0 && volume <= 1)
        voiceVolume.value = volume;
    } catch (_) {
      /* El estado principal muestra los errores de almacenamiento. */
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Profile?>(
    future: _profile,
    builder: (context, snapshot) {
      if (snapshot.hasError)
        return const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: AppText(
                'No se pudo abrir el almacenamiento. Los datos no se han borrado.',
              ),
            ),
          ),
        );
      if (snapshot.connectionState != ConnectionState.done)
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      return snapshot.data == null
          ? WelcomeScreen(repository: widget.repository)
          : HomeShell(repository: widget.repository, initial: snapshot.data!);
    },
  );
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.repository});
  final LocalRepository repository;
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  Future<void> start() async {
    final profile = await Navigator.push<Profile>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(repository: widget.repository),
      ),
    );
    if (profile != null && mounted)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              HomeShell(repository: widget.repository, initial: profile),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final quechua = inQuechua(context);
    return ReadingScaffold(
      appBar: const BrandBar(pattern: true),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: bounds.maxHeight - 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Image.asset(
                      'assets/figma/1d910.png',
                      width: 180,
                      height: 180,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(child: SectionTitle('Bienvenida')),
                  const SizedBox(height: 16),
                  const AppText(
                    'Elige tu idioma',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    'Runasimi (quechua)',
                    secondary: !quechua,
                    onPressed: () => setLanguage(widget.repository, true),
                    icon: art(quechua ? 'fc97b' : 'df5ef', size: 26),
                  ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    'Español',
                    secondary: quechua,
                    onPressed: () => setLanguage(widget.repository, false),
                    icon: art(quechua ? 'df5ef' : 'fc97b', size: 26),
                  ),
                  const SizedBox(height: 16),
                  const AppText(
                    'Guía rápida',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in [
                          ('023fd', '1\nRegístrate'),
                          ('d4cce', '2\nTus controles'),
                          ('dad00', '3\nPide ayuda'),
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: RoundedCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 6,
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 120,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CircleAvatar(
                                        radius: 32,
                                        backgroundColor: cream,
                                        child: art(item.$1, size: 36),
                                      ),
                                      const SizedBox(height: 8),
                                      AppText(
                                        item.$2,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton('Empezar →', onPressed: start),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.repository, this.initial});
  final LocalRepository repository;
  final Profile? initial;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, community, age;
  late String registrant;
  DateTime? period;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.initial?.name);
    community = TextEditingController(text: widget.initial?.community);
    age = TextEditingController(text: widget.initial?.age?.toString());
    registrant = widget.initial?.registrant ?? 'Yo';
    period = widget.initial?.lastPeriod;
  }

  @override
  void dispose() {
    name.dispose();
    community.dispose();
    age.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate() || saving) return;
    setState(() => saving = true);
    final p = Profile(
      name: name.text.trim(),
      community: community.text.trim(),
      registrant: registrant,
      age: int.tryParse(age.text),
      lastPeriod: period,
    );
    try {
      await widget.repository.saveProfile(p);
      if (mounted) Navigator.pop(context, p);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('No se pudieron guardar los datos.')),
        );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    body: SafeArea(
      child: Form(
        key: form,
        child: ScreenList(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionTitle('Mis datos'),
            const SizedBox(height: 18),
            const AppText(
              '¿Quién hace el registro?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final item in [
                  ('Yo', '2e957'),
                  ('Un familiar', '933fa'),
                  ('Agente comunitario', '8c2e8'),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => setState(() => registrant = item.$1),
                        child: Container(
                          height: 96,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: registrant == item.$1 ? rose : Colors.white,
                            border: Border.all(
                              color: registrant == item.$1
                                  ? wine
                                  : const Color(0xffecd2db),
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              art(item.$2),
                              const SizedBox(height: 4),
                              AppText(
                                item.$1,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              maxLength: 100,
              decoration: const InputDecoration(
                label: AppText('Nombre'),
                counterText: '',
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? tr(context, 'Ingresa tu nombre')
                  : null,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 105,
                  child: TextFormField(
                    controller: age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(label: AppText('Edad')),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < 1 || n > 120
                          ? tr(context, 'Revisa la edad')
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: community,
                    decoration: const InputDecoration(
                      label: AppText('Comunidad'),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? tr(context, 'Ingresa tu comunidad')
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            RoundedCard(
              onTap: () async {
                final now = DateTime.now();
                final d = await pickDate(
                  context: context,
                  initialDate: period ?? now,
                  firstDate: DateTime(now.year - 2),
                  lastDate: now,
                );
                if (d != null) setState(() => period = d);
              },
              child: Row(
                children: [
                  Expanded(
                    child: AppText(
                      period == null
                          ? 'Fecha de la última regla (opcional)'
                          : 'Última regla: ${dateLabel(period!)}',
                    ),
                  ),
                  const Icon(Icons.calendar_month, color: wine),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (period != null)
              RoundedCard(
                color: rose,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      DateUtils.dateOnly(DateTime.now())
                                  .difference(DateUtils.dateOnly(period!))
                                  .inDays >
                              294
                          ? 'Revisa la fecha con tu profesional de salud'
                          : 'Semanas estimadas: ${DateUtils.dateOnly(DateTime.now()).difference(DateUtils.dateOnly(period!)).inDays ~/ 7}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      'Fecha probable de parto: ${dateLabel(DateTime(period!.year, period!.month, period!.day + 280))}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 6),
                    const AppText(
                      'Es una estimación basada en la última regla. Confírmala con tu profesional de salud.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            PrimaryButton('Guardar', onPressed: saving ? null : save),
          ],
        ),
      ),
    ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.repository, required this.initial});
  final LocalRepository repository;
  final Profile initial;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late Profile profile;
  int tab = 0;
  int? mood;
  @override
  void initState() {
    super.initState();
    profile = widget.initial;
    navigationTab.value = 0;
    navigationTab.addListener(_syncTab);
  }

  @override
  void dispose() {
    navigationTab.removeListener(_syncTab);
    super.dispose();
  }

  void _syncTab() {
    if (!mounted) return;
    Voice.stop();
    setState(() => tab = navigationTab.value);
  }

  void selectTab(int value) {
    if (navigationTab.value != value) {
      navigationTab.value = value;
    } else if (tab != value) {
      setState(() => tab = value);
    }
  }

  void push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  @override
  Widget build(BuildContext context) {
    final screens = [
      home(),
      ControlsScreen(repository: widget.repository, embedded: true),
      AlertScreen(repository: widget.repository, embedded: true),
      SettingsScreen(repository: widget.repository, embedded: true),
    ];
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && tab != 0) selectTab(0);
      },
      child: ReadingScaffold(
        appBar: BrandBar(
          pattern: tab == 0,
          onBack: tab == 0 ? null : () => selectTab(0),
        ),
        body: SafeArea(child: screens[tab]),
        bottomNavigationBar: FigNavigation(
          selected: tab,
          onSelected: selectTab,
        ),
      ),
    );
  }

  Widget home() {
    final p = profile.lastPeriod;
    final days = p == null ? null : DateTime.now().difference(p).inDays;
    final valid = days != null && days >= 0 && days <= 294;
    return ScreenList(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle('Hola, ${profile.name.split(' ').first}'),
        const SizedBox(height: 16),
        RoundedCard(
          color: rose,
          child: Row(
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: cream,
                child: art('922fa', size: 68),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      valid ? 'Semana estimada ${days ~/ 7}' : 'Tu embarazo',
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AppText(
                      valid
                          ? 'Parto probable estimado ${dateLabel(p!.add(const Duration(days: 280)))}'
                          : 'Completa o confirma tus fechas con tu obstetra.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<String?>(
          future: profileNextControl(),
          builder: (context, snapshot) {
            final next = snapshot.data == null
                ? null
                : DateTime.tryParse(snapshot.data!);
            final text = next == null
                ? 'Agrega tu próxima cita'
                : '${dateLabel(next)} · ${TimeOfDay.fromDateTime(next).format(context)}';
            return RoundedCard(
              onTap: () => selectTab(1),
              child: Row(
                children: [
                  art('43c29', size: 32),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppText(
                          'Próximo control prenatal:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        AppText(
                          text,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        const AppText(
          '¿Cómo estás hoy?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final item in [
              (0, '19f94', 'Bien'),
              (1, '2a703', 'Regular'),
              (2, 'b5e8c', 'Mal'),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: RoundedCard(
                    color: mood == item.$1 ? rose : Colors.white,
                    onTap: () => setState(() => mood = item.$1),
                    child: Column(
                      children: [
                        AnimatedScale(
                          scale: mood == item.$1 ? 1.18 : 1,
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutBack,
                          child: art(item.$2, size: 36),
                        ),
                        const SizedBox(height: 5),
                        AppText(
                          item.$3,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: mood == 2
              ? TextButton.icon(
                  onPressed: () => selectTab(2),
                  icon: const Icon(Icons.warning_amber_rounded),
                  label: const AppText('Ver señales y pedir orientación'),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: homeTile('1f426', 'Mis controles', () => selectTab(1)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: homeTile(
                '8c906',
                'Educación',
                () => push(EducationScreen(repository: widget.repository)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: homeTile('a2b80', 'Señales de alerta', () => selectTab(2)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: homeTile(
                '6d486',
                'Pedir ayuda',
                () => push(SupportScreen(repository: widget.repository)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          'Mi plan de parto',
          secondary: true,
          icon: art('3f54b', size: 24),
          onPressed: () => push(BirthPlanScreen(repository: widget.repository)),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () async {
            final p = await Navigator.push<Profile>(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileScreen(
                  repository: widget.repository,
                  initial: profile,
                ),
              ),
            );
            if (p != null && mounted) setState(() => profile = p);
          },
          child: const AppText('Editar mis datos'),
        ),
      ],
    );
  }

  Widget homeTile(String id, String title, VoidCallback onTap) => RoundedCard(
    color: rose,
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          art(id, size: 30),
          const SizedBox(height: 4),
          AppText(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
  Future<String?> profileNextControl() async {
    final repo = widget.repository;
    return repo is SettingsRepository
        ? (repo as SettingsRepository).getSetting('next_control')
        : null;
  }
}
