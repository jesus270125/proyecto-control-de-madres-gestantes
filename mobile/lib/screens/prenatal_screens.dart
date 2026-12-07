import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/local_repository.dart';
import '../design.dart';
import '../language.dart';
import '../localized_pickers.dart';
import 'appointment.dart';
import 'core_screens.dart';
import 'support_screens.dart';
import 'mini_calendar.dart';

class ControlsScreen extends StatefulWidget {
  const ControlsScreen({
    super.key,
    required this.repository,
    this.embedded = false,
  });
  final LocalRepository repository;
  final bool embedded;
  @override
  State<ControlsScreen> createState() => _ControlsScreenState();
}

class _ControlsScreenState extends State<ControlsScreen> {
  late Future<List<PrenatalControl>> controls;
  DateTime? nextDate;
  @override
  void initState() {
    super.initState();
    refresh();
    loadDate();
  }

  void refresh() {
    controls = widget.repository.getControls();
  }

  Future<void> loadDate() async {
    final r = widget.repository;
    if (r is SettingsRepository) {
      final s = await (r as SettingsRepository).getSetting('next_control');
      if (mounted && s != null) setState(() => nextDate = DateTime.tryParse(s));
    }
  }

  Future<void> chooseDate([DateTime? selected]) async {
    final now = DateTime.now();
    final lastDate = DateTime(now.year + 2, now.month, now.day);
    final d =
        selected ??
        await pickDate(
          context: context,
          initialDate:
              nextDate != null &&
                  nextDate!.isAfter(now) &&
                  !nextDate!.isAfter(lastDate)
              ? nextDate!
              : now,
          firstDate: DateTime(now.year, now.month, now.day),
          lastDate: lastDate,
        );
    if (d == null || !mounted) return;
    if (DateUtils.dateOnly(d).isAfter(lastDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: AppText('Elige una fecha más cercana.')),
      );
      return;
    }
    final time = await pickTime(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return;
    final value = DateTime(d.year, d.month, d.day, time.hour, time.minute);
    final r = widget.repository;
    if (r is SettingsRepository)
      await (r as SettingsRepository).saveSetting(
        'next_control',
        value.toIso8601String(),
      );
    if (mounted) {
      setState(() => nextDate = value);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: AppText('Cita guardada en Wawayki.')),
      );
    }
  }

  Future<void> addCalendarReminder() async {
    final date = nextDate;
    if (date == null) return;
    try {
      await const MethodChannel(
        'rimaykullayki/calendar',
      ).invokeMethod<bool>('addEvent', {'start': date.millisecondsSinceEpoch});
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

  Future<void> add() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ControlFormScreen(repository: widget.repository),
      ),
    );
    if (saved == true && mounted) setState(refresh);
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<PrenatalControl>>(
      future: controls,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Center(
            child: AppText('No se pudieron cargar los controles.'),
          );
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final list = snapshot.data!;
        final date = nextDate;
        final status = date == null
            ? null
            : appointmentStatus(date, list, DateTime.now());
        return ScreenList(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionTitle('Mis controles'),
            const SizedBox(height: 16),
            AppointmentCard(
              date: date,
              controls: list,
              onOpen: () => chooseDate(),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              status == AppointmentStatus.past
                  ? 'Reprogramar cita'
                  : 'Elegir fecha',
              secondary: true,
              onPressed: () => chooseDate(),
            ),
            if (status == AppointmentStatus.scheduled) ...[
              TextButton.icon(
                onPressed: addCalendarReminder,
                icon: const Icon(Icons.event_available_outlined),
                label: const AppText('Agregar al calendario del teléfono'),
              ),
              const AppText(
                'Para recibir un recordatorio, guarda el evento y activa el aviso en tu calendario.',
              ),
            ],
            const SizedBox(height: 8),
            PrimaryButton(
              'Registrar control',
              onPressed: add,
              icon: const Icon(Icons.add),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              'Carné prenatal digital',
              secondary: true,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PrenatalCardScreen(controls: list),
                ),
              ),
            ),
            const SizedBox(height: 16),
            MiniCalendar(
              next: nextDate,
              controls: list,
              onSelect: (date) => chooseDate(date),
            ),
            const SizedBox(height: 16),
            const AppText(
              'Historial de controles',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              const RoundedCard(
                child: AppText('Aún no has registrado controles.'),
              )
            else
              ...list.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: RoundedCard(
                    child: Row(
                      children: [
                        art('3154b', size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                '${dateLabel(c.date)}\n${c.weight} kg · ${c.systolic}/${c.diastolic} mmHg · ${c.hemoglobin} g/dL',
                              ),
                              if (c.vaccines.isNotEmpty)
                                AppText('Vacunas: ${c.vaccines}'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const AppText(
              'La fecha de la cita se guarda en este teléfono. Confírmala con tu establecimiento.',
              style: TextStyle(fontSize: 13),
            ),
          ],
        );
      },
    );
    return widget.embedded
        ? body
        : ReadingScaffold(
            appBar: const BrandBar(),
            bottomNavigationBar: const FigNavigation(selected: 1),
            body: SafeArea(child: body),
          );
  }
}

class ControlFormScreen extends StatefulWidget {
  const ControlFormScreen({super.key, required this.repository});
  final LocalRepository repository;
  @override
  State<ControlFormScreen> createState() => _ControlFormScreenState();
}

class _ControlFormScreenState extends State<ControlFormScreen> {
  final key = GlobalKey<FormState>();
  final weight = TextEditingController(),
      sys = TextEditingController(),
      dia = TextEditingController(),
      hb = TextEditingController(),
      vaccines = TextEditingController();
  DateTime date = DateTime.now();
  bool saving = false;
  @override
  void dispose() {
    weight.dispose();
    sys.dispose();
    dia.dispose();
    hb.dispose();
    vaccines.dispose();
    super.dispose();
  }

  double? number(String? s) =>
      double.tryParse((s ?? '').trim().replaceAll(',', '.'));
  String? validNumber(String? s) {
    final n = number(s);
    return n == null || !n.isFinite || n <= 0
        ? tr(context, 'Ingresa un número mayor que cero')
        : null;
  }

  String? validInt(String? s) {
    final n = int.tryParse((s ?? '').trim());
    return n == null || n <= 0
        ? tr(context, 'Ingresa un número entero mayor que cero')
        : null;
  }

  Future<void> save() async {
    if (!key.currentState!.validate() || saving) return;
    setState(() => saving = true);
    try {
      await widget.repository.addControl(
        PrenatalControl(
          date: DateTime(date.year, date.month, date.day),
          weight: number(weight.text)!,
          systolic: int.parse(sys.text.trim()),
          diastolic: int.parse(dia.text.trim()),
          hemoglobin: number(hb.text)!,
          vaccines: vaccines.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('No se pudo guardar el control.')),
        );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 1),
    body: SafeArea(
      child: Form(
        key: key,
        child: ScreenList(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionTitle('Registrar control'),
            const SizedBox(height: 16),
            RoundedCard(
              onTap: () async {
                final d = await pickDate(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => date = d);
              },
              child: Row(
                children: [
                  const Icon(Icons.calendar_month, color: wine),
                  const SizedBox(width: 12),
                  AppText('Fecha: ${dateLabel(date)}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            field('ec0b9', 'Peso (kg)', weight, validNumber),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: field('f8a18', 'Sistólica', sys, validInt)),
                const SizedBox(width: 8),
                Expanded(child: field('f8a18', 'Diastólica', dia, validInt)),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4, left: 8),
              child: AppText(
                'Presión arterial (mmHg)',
                style: TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            field('eb710', 'Hemoglobina (g/dL)', hb, validNumber),
            const SizedBox(height: 12),
            TextFormField(
              controller: vaccines,
              maxLength: 200,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                label: AppText('Vacunas (opcional)'),
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(12),
                  child: art('e6627', size: 26),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const AppText(
              'Copia los valores de tu control. La aplicación no interpreta los resultados.',
            ),
            const SizedBox(height: 16),
            PrimaryButton('Guardar', onPressed: saving ? null : save),
          ],
        ),
      ),
    ),
  );
  Widget field(
    String icon,
    String label,
    TextEditingController controller,
    String? Function(String?) validator,
  ) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      contentPadding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      label: AppText(label),
      prefixIcon: Padding(
        padding: const EdgeInsets.all(12),
        child: art(icon, size: 26),
      ),
    ),
  );
}

class PrenatalCardScreen extends StatelessWidget {
  const PrenatalCardScreen({super.key, required this.controls});
  final List<PrenatalControl> controls;
  Future<Uint8List> pdf(
    BuildContext context,
    List<PrenatalControl> entries,
  ) async {
    final title = tr(context, 'Carné prenatal digital');
    final guidance = tr(
      context,
      'Registro personal. Consultar y validar con el personal de salud.',
    );
    final headers = [
      'Fecha',
      'Peso kg',
      'Presión mmHg',
      'Hemoglobina g/dL',
    ].map((label) => tr(context, label)).toList();
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Nunito.ttf'));
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        theme: pw.ThemeData.withFont(base: font, bold: font),
        build: (_) => [
          pw.Header(level: 0, text: title),
          pw.Text(guidance),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: entries
                .map(
                  (c) => [
                    dateLabel(c.date),
                    '${c.weight}',
                    '${c.systolic}/${c.diastolic}',
                    '${c.hemoglobin}',
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    return doc.save();
  }

  Future<void> share(
    BuildContext context,
    List<PrenatalControl> entries,
  ) async {
    try {
      final message = tr(context, 'Mi carné prenatal');
      final bytes = await pdf(context, entries);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/carne-prenatal.pdf');
      await f.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(f.path)], text: message),
      );
    } catch (_) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('No se pudo compartir el archivo.')),
        );
    }
  }

  Future<void> download(BuildContext context) async {
    try {
      final saved = await const MethodChannel(
        'rimaykullayki/files',
      ).invokeMethod<bool>('savePdf', {'bytes': await pdf(context, controls)});
      if (context.mounted && saved == true)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: AppText('Carné guardado.')));
    } catch (_) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('No se pudo guardar el archivo.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 1),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ScreenList(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionTitle('Carné prenatal digital'),
                const SizedBox(height: 16),
                if (MediaQuery.textScalerOf(context).scale(14) >= 20) ...[
                  for (final control in controls)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ControlDetails(control: control),
                    ),
                ] else
                  RoundedCard(
                    padding: EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Table(
                        defaultVerticalAlignment:
                            TableCellVerticalAlignment.middle,
                        columnWidths: const {
                          0: FlexColumnWidth(1.08),
                          1: FlexColumnWidth(.72),
                          2: FlexColumnWidth(.94),
                          3: FlexColumnWidth(1.28),
                        },
                        border: const TableBorder(
                          horizontalInside: BorderSide(color: rose),
                        ),
                        children: [
                          const TableRow(
                            decoration: BoxDecoration(color: rose),
                            children: [
                              Cell('Fecha', heading: true),
                              Cell('Peso\n(kg)', heading: true),
                              Cell('Presión\n(mmHg)', heading: true),
                              Cell('Hemoglobina\n(g/dL)', heading: true),
                            ],
                          ),
                          for (final c in controls)
                            TableRow(
                              children: [
                                Cell(dateLabel(c.date), readLabel: 'Fecha'),
                                Cell('${c.weight}', readLabel: 'Peso (kg)'),
                                Cell(
                                  '${c.systolic}/${c.diastolic}',
                                  readLabel: 'Presión arterial (mmHg)',
                                ),
                                Cell(
                                  '${c.hemoglobin}',
                                  readLabel: 'Hemoglobina (g/dL)',
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                if (controls.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: AppText('Aún no tienes controles registrados.'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                PrimaryButton(
                  'Descargar',
                  onPressed: controls.isEmpty ? null : () => download(context),
                  icon: const Icon(Icons.download_outlined),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  'Compartir',
                  secondary: true,
                  onPressed: controls.isEmpty
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CardSharePreview(
                              controls: controls,
                              onShare: share,
                            ),
                          ),
                        ),
                  icon: const Icon(Icons.share_outlined),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ControlDetails extends StatelessWidget {
  const ControlDetails({super.key, required this.control});
  final PrenatalControl control;

  @override
  Widget build(BuildContext context) => RoundedCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value) in [
          ('Fecha', dateLabel(control.date)),
          ('Peso (kg)', '${control.weight}'),
          (
            'Presión arterial (mmHg)',
            '${control.systolic}/${control.diastolic}',
          ),
          ('Hemoglobina (g/dL)', '${control.hemoglobin}'),
        ])
          ReadAs(
            phrases: [tr(context, label), value],
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: AppText('${tr(context, label)}: $value'),
            ),
          ),
      ],
    ),
  );
}

class CardSharePreview extends StatefulWidget {
  const CardSharePreview({
    super.key,
    required this.controls,
    required this.onShare,
  });
  final List<PrenatalControl> controls;
  final Future<void> Function(BuildContext, List<PrenatalControl>) onShare;

  @override
  State<CardSharePreview> createState() => _CardSharePreviewState();
}

class _CardSharePreviewState extends State<CardSharePreview> {
  bool all = false;
  bool sharing = false;

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.controls]
      ..sort((a, b) => b.date.compareTo(a.date));
    final entries = all ? sorted : sorted.take(3).toList();
    return ReadingScaffold(
      appBar: const BrandBar(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ScreenList(
                padding: const EdgeInsets.all(16),
                children: [
                  const SectionTitle('Revisar antes de compartir'),
                  const SizedBox(height: 12),
                  const AppText(
                    'El PDF incluye las fechas y las mediciones que ves aquí.',
                  ),
                  if (sorted.length > 3)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const AppText('Incluir todos los controles'),
                      subtitle: const AppText(
                        'Si está desactivado, se incluyen los tres más recientes.',
                      ),
                      value: all,
                      onChanged: sharing
                          ? null
                          : (value) => setState(() => all = value),
                    ),
                  if (entries.isNotEmpty)
                    AppText(
                      '${tr(context, 'Periodo')} · ${dateLabel(entries.last.date)} – ${dateLabel(entries.first.date)}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  const SizedBox(height: 8),
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ControlDetails(control: entry),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: PrimaryButton(
                'Compartir PDF',
                icon: const Icon(Icons.share_outlined),
                onPressed: entries.isEmpty || sharing
                    ? null
                    : () async {
                        setState(() => sharing = true);
                        try {
                          await widget.onShare(context, entries);
                        } finally {
                          if (mounted) setState(() => sharing = false);
                        }
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Cell extends StatelessWidget {
  const Cell(this.value, {super.key, this.heading = false, this.readLabel});
  final String? readLabel;
  final String value;
  final bool heading;

  @override
  Widget build(BuildContext context) => ReadAs(
    phrases: [
      if (readLabel != null) tr(context, readLabel!),
      tr(context, value),
    ],
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: heading ? 72 : 88),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
        child: Center(
          child: AppText(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: heading ? 12 : 16,
              fontWeight: heading ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    ),
  );
}

class AlertScreen extends StatefulWidget {
  const AlertScreen({
    super.key,
    required this.repository,
    this.embedded = false,
  });
  final LocalRepository repository;
  final bool embedded;
  @override
  State<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends State<AlertScreen> {
  int index = 0;
  final alarmKey = GlobalKey();
  final questions = const [
    '¿Tienes dolor de cabeza intenso o persistente?',
    '¿Tienes visión borrosa?',
    '¿Tienes sangrado vaginal?',
    '¿Tienes hinchazón repentina de cara o manos?',
    '¿Tienes fiebre?',
    '¿Has notado que tu bebé se mueve menos de lo habitual?',
  ];
  late final answers = List<bool?>.filled(questions.length, null);
  static const illustrations = [
    '60005',
    'be81f',
    '1527e',
    '939a9',
    'b0ab2',
    'fbd05',
  ];

  void go(int nextIndex) {
    Voice.stop();
    setState(() => index = nextIndex);
  }

  void next() {
    if (index < questions.length - 1) {
      go(index + 1);
    } else if (answers.every((item) => item != null)) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AlertResultScreen(
            questions: questions,
            answers: answers.cast<bool>().toList(),
            repository: widget.repository,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = answers[index];
    final body = Column(
      children: [
        Expanded(
          child: ScreenList(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionTitle('Cuestionario de síntomas'),
              if (answers.contains(true)) ...[
                const SizedBox(height: 12),
                AlarmAdvice(key: alarmKey, repository: widget.repository),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var i = 0; i < questions.length; i++) ...[
                    if (i != 0) const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 8,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: i <= index ? wine : rose,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              AppText('Paso ${index + 1} de ${questions.length}'),
              const SizedBox(height: 16),
              RoundedCard(
                color: rose,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.white,
                        child: ListenButton(questions[index]),
                      ),
                    ),
                    art(illustrations[index], size: 44),
                    const SizedBox(height: 16),
                    AppText(
                      questions[index],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: answer('Sí', Icons.check, value == true, true),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: answer('No', Icons.close, value == false, false),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const AppText(
                'Si tienes una emergencia, busca atención sin esperar a terminar el cuestionario.',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  '← Atrás',
                  secondary: true,
                  onPressed: () {
                    if (index > 0) {
                      go(index - 1);
                    } else if (widget.embedded) {
                      navigationTab.value = 0;
                    } else {
                      Navigator.maybePop(context);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PrimaryButton(
                  index + 1 == questions.length
                      ? 'Ver resultado'
                      : 'Siguiente →',
                  onPressed: value == null ? null : next,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return widget.embedded
        ? body
        : ReadingScaffold(
            appBar: const BrandBar(),
            bottomNavigationBar: const FigNavigation(selected: 2),
            body: SafeArea(child: body),
          );
  }

  Widget answer(String label, IconData icon, bool selected, bool value) =>
      SizedBox(
        height: 96,
        child: RoundedCard(
          color: selected ? wine : rose,
          onTap: () {
            final firstAlarm = value && !answers.contains(true);
            setState(() => answers[index] = value);
            if (firstAlarm)
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final banner = alarmKey.currentContext;
                if (banner != null)
                  Scrollable.ensureVisible(
                    banner,
                    duration: const Duration(milliseconds: 180),
                  );
              });
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: selected ? Colors.white : ink),
              const SizedBox(width: 12),
              Flexible(
                child: AppText(
                  label,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class AlarmAdvice extends StatelessWidget {
  const AlarmAdvice({super.key, required this.repository});
  final LocalRepository repository;

  @override
  Widget build(BuildContext context) => RoundedCard(
    color: const Color(0xFFFFE1DE),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_rounded, color: urgentRed, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: const AppText(
                  'Señal de alarma: busca atención ahora.',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const AppText('Acude al establecimiento de salud más cercano.'),
        const SizedBox(height: 8),
        PrimaryButton(
          'Qué hacer',
          color: urgentRed,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  AlertGuidanceScreen(hasDanger: true, repository: repository),
            ),
          ),
        ),
      ],
    ),
  );
}

class AlertResultScreen extends StatelessWidget {
  const AlertResultScreen({
    super.key,
    required this.questions,
    required this.answers,
    required this.repository,
  });
  final List<String> questions;
  final List<bool> answers;
  final LocalRepository repository;
  @override
  Widget build(BuildContext context) {
    final any = answers.any((a) => a);
    return ReadingScaffold(
      appBar: const BrandBar(),
      bottomNavigationBar: const FigNavigation(selected: 2),
      body: SafeArea(
        child: ScreenList(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionTitle('Estado de encuesta'),
            const SizedBox(height: 16),
            if (any)
              AlarmAdvice(repository: repository)
            else
              RoundedCard(
                color: const Color(0xFFFFF1C6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppText(
                      'No se reportaron señales en estas preguntas. La encuesta no descarta complicaciones.',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PrimaryButton(
                      'Qué hacer',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AlertGuidanceScreen(
                            hasDanger: false,
                            repository: repository,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            RoundedCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(14),
                    child: Row(
                      children: [
                        SizedBox(width: 30, child: AppText('N°')),
                        Expanded(
                          child: AppText(
                            'Pregunta',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        AppText(
                          'Respuesta',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < questions.length; i++)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: i.isEven
                            ? rose.withValues(alpha: .5)
                            : Colors.white,
                        border: const Border(top: BorderSide(color: rose)),
                      ),
                      child: Row(
                        children: [
                          SizedBox(width: 30, child: AppText('${i + 1}')),
                          Expanded(child: AppText(questions[i])),
                          const SizedBox(width: 8),
                          AppText(
                            answers[i] ? 'Sí' : 'No',
                            style: TextStyle(
                              color: answers[i] ? Colors.red.shade800 : ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 10),
            const AppText('Orientación general, no es un diagnóstico médico.'),
          ],
        ),
      ),
    );
  }
}

class AlertGuidanceScreen extends StatelessWidget {
  const AlertGuidanceScreen({
    super.key,
    required this.hasDanger,
    required this.repository,
  });
  final bool hasDanger;
  final LocalRepository repository;

  @override
  Widget build(BuildContext context) => ReadingScaffold(
    appBar: const BrandBar(),
    bottomNavigationBar: const FigNavigation(selected: 2),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ScreenList(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionTitle('Qué hacer'),
                const SizedBox(height: 16),
                RoundedCard(
                  color: hasDanger ? urgentRed : const Color(0xFFFFB600),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 36,
                        color: hasDanger ? Colors.white : ink,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppText(
                          hasDanger
                              ? 'Busca atención inmediatamente'
                              : 'Consulta si tienes dudas',
                          style: TextStyle(
                            color: hasDanger ? Colors.white : ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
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
                        'Descripción',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppText(
                        hasDanger
                            ? 'Acude ahora al establecimiento de salud. Pide a una persona de confianza que te acompañe y ayuda para trasladarte.'
                            : 'Si te sientes mal o tienes alguna preocupación, comunícate con tu establecimiento de salud. No ignores síntomas nuevos.',
                      ),
                      const SizedBox(height: 8),
                      const AppText('Ten tu carné a la mano.'),
                    ],
                  ),
                ),
                if (hasDanger) ...[
                  const SizedBox(height: 12),
                  const AbancayHospitalCard(),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ContactShortcut(
                  repository: repository,
                  keyName: hasDanger ? 'emergency_phone' : 'hospital_phone',
                  callLabel: hasDanger
                      ? 'Emergencia: llamar'
                      : 'Llamar al establecimiento',
                  color: hasDanger ? urgentRed : null,
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  'Llamar al agente comunitario',
                  secondary: true,
                  onPressed: () =>
                      dialSetting(context, repository, 'agent_phone'),
                  icon: const Icon(Icons.call_outlined),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  hasDanger ? 'Cómo trasladarme' : 'Volver a Inicio',
                  secondary: true,
                  icon: Icon(
                    hasDanger ? Icons.map_outlined : Icons.home_outlined,
                  ),
                  onPressed: () {
                    if (hasDanger) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BirthPlanScreen(
                            repository: repository,
                            initialDetail: 1,
                          ),
                        ),
                      );
                    } else {
                      navigationTab.value = 0;
                      Navigator.of(context).popUntil((route) => route.isFirst);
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
}
