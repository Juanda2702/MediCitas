import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/doctor.dart';
import '../viewmodels/patient_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_status.dart';
import '../widgets/patient_components.dart';

class PatientDoctors extends StatelessWidget {
  const PatientDoctors({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PatientViewModel>();
    final doctors = model.filteredDoctors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PatientHeading('Directorio médico'),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: model.query,
          onChanged: model.setQuery,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            labelText: 'Buscar por nombre o especialidad',
            prefixIcon: Icon(Icons.search_rounded),
            fillColor: Colors.white,
          ),
        ),
        if (model.specialties.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilterChip(
                label: const Text('Todas'),
                selected: model.specialty == null,
                onSelected: (_) => model.filter(null),
              ),
              for (final specialty in model.specialties)
                FilterChip(
                  label: Text(specialty),
                  selected: model.specialty == specialty,
                  onSelected: (enabled) =>
                      model.filter(enabled ? specialty : null),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        if (model.doctorsError case final error?)
          PatientEmpty(
            icon: Icons.cloud_off_outlined,
            title: error,
            description: 'Revisa tu conexión e inténtalo de nuevo.',
            action: 'Reintentar',
            onPressed: model.reload,
          )
        else if (model.doctors == null)
          const AppLoading(label: 'Consultando el directorio')
        else if (doctors.isEmpty)
          PatientEmpty(
            icon: Icons.medical_services_outlined,
            title: model.doctors!.isEmpty
                ? 'Aún no hay médicos disponibles'
                : 'No encontramos coincidencias',
            description: model.doctors!.isEmpty
                ? 'Los médicos aparecerán aquí cuando la clínica habilite su directorio.'
                : 'Prueba con otro nombre o especialidad.',
          )
        else
          for (final doctor in doctors)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DoctorCard(doctor, onTap: () => model.openDoctor(doctor)),
            ),
      ],
    );
  }
}

class DoctorDetail extends StatelessWidget {
  const DoctorDetail({super.key, required this.doctor});

  final Doctor doctor;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PatientViewModel>();
    final typography = Theme.of(context).textTheme;
    final selection = model.selection;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PatientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DoctorAvatar(doctor, size: 74),
              const SizedBox(height: 13),
              Text(
                doctor.name,
                style: typography.headlineSmall?.copyWith(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(doctor.specialty, style: typography.titleMedium),
              if (doctor.rating case final rating?) ...[
                const SizedBox(height: 6),
                Text('★ ${NumberFormat('0.0', 'es_MX').format(rating)} de 5'),
              ],
              const SizedBox(height: 14),
              Text(
                doctor.description.isEmpty
                    ? 'Selecciona una fecha disponible para consultar con este médico.'
                    : doctor.description,
              ),
              if (doctor.experience.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Experiencia',
                  style: typography.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(doctor.experience),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        const PatientHeading('Horarios disponibles'),
        const SizedBox(height: 10),
        if (model.schedulesError case final error?)
          PatientEmpty(
            icon: Icons.cloud_off_outlined,
            title: error,
            description: 'Intenta actualizar la disponibilidad.',
            action: 'Reintentar',
            onPressed: model.loadSchedules,
          )
        else if (model.schedules == null)
          const AppLoading(label: 'Consultando disponibilidad')
        else if (model.days.isEmpty)
          const PatientEmpty(
            icon: Icons.event_busy_outlined,
            title: 'Sin horarios disponibles',
            description: 'Puedes volver más tarde o elegir otro médico.',
          )
        else ...[
          PatientCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Elige una fecha',
                  style: typography.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final day in model.days)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            showCheckmark: false,
                            label: Semantics(
                              label: patientDate(day),
                              excludeSemantics: true,
                              child: SizedBox(
                                width: 46,
                                child: Column(
                                  children: [
                                    Text(
                                      DateFormat('EEE', 'es_MX').format(day),
                                      style: typography.labelMedium,
                                    ),
                                    Text(
                                      '${day.day}',
                                      style: typography.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM', 'es_MX').format(day),
                                      style: typography.labelMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            selected: model.day == day,
                            onSelected: model.busy
                                ? null
                                : (_) => model.chooseDay(day),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Elige una hora',
                  style: typography.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text('Hora local del dispositivo', style: typography.bodySmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final slot in model.slotsForDay)
                      ChoiceChip(
                        label: Text(patientHour(slot.startsAt)),
                        selected: selection?.id == slot.id,
                        onSelected: model.busy
                            ? null
                            : (_) => model.chooseSlot(slot),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (model.confirmation == selection?.id &&
              selection != null &&
              model.canReserve)
            PatientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Confirma tu cita',
                    style: typography.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${doctor.name} · ${patientDate(selection.startsAt)} a las ${patientHour(selection.startsAt)}',
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Confirmar cita',
                    onPressed: model.busy ? null : model.reserve,
                  ),
                  TextButton(
                    onPressed: model.busy ? null : () => model.ask(null),
                    child: const Text('Seguir eligiendo'),
                  ),
                ],
              ),
            )
          else
            AppButton(
              label: 'Reservar cita',
              onPressed: model.busy || !model.canReserve
                  ? null
                  : () => model.ask(selection!.id),
            ),
        ],
      ],
    );
  }
}
