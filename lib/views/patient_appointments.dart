import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/appointment.dart';
import '../viewmodels/patient_viewmodel.dart';
import '../widgets/app_status.dart';
import '../widgets/patient_components.dart';

class PatientAppointments extends StatelessWidget {
  const PatientAppointments({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PatientViewModel>();
    final items = model.history ? model.past : model.upcoming;
    final cancelled = items.where(
      (item) => item.status == AppointmentStatus.cancelada,
    );
    final past = items.where(
      (item) => item.status != AppointmentStatus.cancelada,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Próximas'),
              selected: !model.history,
              onSelected: model.busy ? null : (_) => model.navigate(2),
            ),
            ChoiceChip(
              label: const Text('Historial'),
              selected: model.history,
              onSelected: model.busy
                  ? null
                  : (_) => model.navigate(2, showHistory: true),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (model.appointmentsError case final error?)
          PatientEmpty(
            icon: Icons.cloud_off_outlined,
            title: error,
            description: 'Revisa tu conexión e inténtalo de nuevo.',
            action: 'Reintentar',
            onPressed: model.reload,
          )
        else if (model.appointments == null)
          const AppLoading(label: 'Consultando tus citas')
        else if (items.isEmpty)
          PatientEmpty(
            icon: model.history
                ? Icons.history_rounded
                : Icons.event_available_outlined,
            title: model.history
                ? 'Tu historial está vacío'
                : 'No tienes citas próximas',
            description: model.history
                ? 'Aquí podrás consultar tus citas pasadas y canceladas.'
                : 'Elige un médico y reserva un horario disponible.',
            action: model.history ? null : 'Buscar médicos',
            onPressed: () => model.navigate(1),
          )
        else if (model.history) ...[
          if (past.isNotEmpty) ...[
            const PatientHeading('Citas pasadas'),
            const SizedBox(height: 10),
            for (final item in past)
              _spaced(AppointmentCard(item, upcoming: false)),
          ],
          if (cancelled.isNotEmpty) ...[
            const PatientHeading('Citas canceladas'),
            const SizedBox(height: 10),
            for (final item in cancelled)
              _spaced(AppointmentCard(item, upcoming: false)),
          ],
        ] else
          for (final item in items)
            _spaced(
              AppointmentCard(
                item,
                upcoming: true,
                actions: _CancelActions(appointment: item),
              ),
            ),
      ],
    );
  }

  Widget _spaced(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: child);
}

class _CancelActions extends StatelessWidget {
  const _CancelActions({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PatientViewModel>();
    final danger = Theme.of(context).colorScheme.error;
    if (model.confirmation != appointment.id) {
      return TextButton(
        onPressed: model.busy ? null : () => model.ask(appointment.id),
        style: TextButton.styleFrom(foregroundColor: danger),
        child: const Text('Cancelar cita'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '¿Quieres cancelar esta cita? El horario volverá a estar disponible.',
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: model.busy ? null : () => model.ask(null),
              child: const Text('Conservar cita'),
            ),
            FilledButton(
              onPressed: model.busy ? null : () => model.cancel(appointment),
              style: FilledButton.styleFrom(backgroundColor: danger),
              child: const Text('Confirmar cancelación'),
            ),
          ],
        ),
      ],
    );
  }
}
