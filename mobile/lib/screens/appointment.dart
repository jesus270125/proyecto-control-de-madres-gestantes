import 'package:flutter/material.dart';

import '../data/local_repository.dart';
import '../design.dart';
import '../language.dart';

enum AppointmentStatus { scheduled, past, recorded }

AppointmentStatus appointmentStatus(
  DateTime date,
  List<PrenatalControl> controls,
  DateTime now,
) {
  if (controls.any((control) => DateUtils.isSameDay(control.date, date))) {
    return AppointmentStatus.recorded;
  }
  return date.isBefore(now)
      ? AppointmentStatus.past
      : AppointmentStatus.scheduled;
}

class AppointmentCard extends StatelessWidget {
  const AppointmentCard({
    super.key,
    required this.date,
    required this.controls,
    required this.onOpen,
    this.failed = false,
  });

  final DateTime? date;
  final List<PrenatalControl> controls;
  final VoidCallback onOpen;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final appointment = date;
    final status = appointment == null
        ? null
        : appointmentStatus(appointment, controls, DateTime.now());
    final title = switch (status) {
      AppointmentStatus.scheduled => 'Próximo control prenatal:',
      AppointmentStatus.past => 'Fecha de control pasada',
      AppointmentStatus.recorded => 'Control realizado',
      null => 'Próximo control prenatal:',
    };
    final localizations = MaterialLocalizations.of(context);
    return RoundedCard(
      color: rose,
      onTap: onOpen,
      child: Row(
        children: [
          Icon(
            status == AppointmentStatus.recorded
                ? Icons.check_circle_outline
                : Icons.calendar_month_outlined,
            color: wine,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (failed) const AppText('No se pudo cargar la cita.'),
                if (appointment == null && !failed)
                  const AppText('Agrega tu próxima cita'),
                if (appointment != null)
                  AppText(
                    '${localizations.formatCompactDate(appointment)} · ${TimeOfDay.fromDateTime(appointment).format(context)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (status == AppointmentStatus.scheduled)
                  const AppText('Programado'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
