import 'package:flutter/material.dart';

import 'language.dart';

Future<DateTime?> pickDate({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  if (!inQuechua(context)) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }
  return _numbers(
    context,
    'Elige la fecha',
    ['Día', 'Mes', 'Año'],
    [initialDate.day, initialDate.month, initialDate.year],
    (values) {
      final date = DateTime(values[2], values[1], values[0]);
      final valid =
          date.day == values[0] &&
          date.month == values[1] &&
          date.year == values[2] &&
          !date.isBefore(DateUtils.dateOnly(firstDate)) &&
          !date.isAfter(DateUtils.dateOnly(lastDate));
      return valid ? date : null;
    },
  );
}

Future<TimeOfDay?> pickTime({
  required BuildContext context,
  required TimeOfDay initialTime,
  String title = 'Elige la hora',
}) {
  if (!inQuechua(context)) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: title,
    );
  }
  return _numbers(
    context,
    title,
    ['Hora (0–23)', 'Minuto'],
    [initialTime.hour, initialTime.minute],
    (values) =>
        values[0] >= 0 && values[0] < 24 && values[1] >= 0 && values[1] < 60
        ? TimeOfDay(hour: values[0], minute: values[1])
        : null,
  );
}

Future<T?> _numbers<T>(
  BuildContext context,
  String title,
  List<String> labels,
  List<int> initial,
  T? Function(List<int>) convert,
) => showDialog<T>(
  context: context,
  builder: (_) => _DateParts(
    title: title,
    labels: labels,
    initial: initial,
    convert: convert,
  ),
);

class _DateParts<T> extends StatefulWidget {
  const _DateParts({
    required this.title,
    required this.labels,
    required this.initial,
    required this.convert,
  });
  final String title;
  final List<String> labels;
  final List<int> initial;
  final T? Function(List<int>) convert;

  @override
  State<_DateParts<T>> createState() => _DatePartsState<T>();
}

class _DatePartsState<T> extends State<_DateParts<T>> {
  late final controllers = widget.initial
      .map((value) => TextEditingController(text: '$value'))
      .toList();
  bool invalid = false;

  void submit() {
    final parts = controllers
        .map((controller) => int.tryParse(controller.text.trim()))
        .toList();
    final value = parts.every((p) => p != null && p >= 0 && p <= 9999)
        ? widget.convert(parts.cast<int>())
        : null;
    if (value == null) {
      setState(() => invalid = true);
    } else {
      Navigator.pop(context, value);
    }
  }

  @override
  void dispose() {
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: AppText(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < controllers.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              controller: controllers[index],
              keyboardType: TextInputType.number,
              decoration: InputDecoration(label: AppText(widget.labels[index])),
            ),
          ),
        if (invalid) const AppText('Revisa los números ingresados.'),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const AppText('Cancelar'),
      ),
      FilledButton(onPressed: submit, child: const AppText('Guardar')),
    ],
  );
}
