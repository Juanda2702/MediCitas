import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/user.dart';
import '../viewmodels/patient_viewmodel.dart';
import '../widgets/app_status.dart';
import '../widgets/patient_components.dart';

class PatientHome extends StatelessWidget {
  const PatientHome({super.key, required this.user});

  final ClinicUser user;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PatientViewModel>();
    final next = model.upcoming.firstOrNull;
    final featured = (model.doctors ?? [])
        .where((item) => item.featured)
        .take(3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.navy, Color(0xFF205C88)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                top: 14,
                right: -19,
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.add_circle_outline_rounded,
                    size: 153,
                    color: Colors.white.withValues(alpha: .10),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.favorite_border_rounded,
                      color: Color(0xFF9DE4D6),
                      size: 25,
                    ),
                    const SizedBox(height: 13),
                    Semantics(
                      header: true,
                      child: Text(
                        'Hola, ${user.name.trim().split(RegExp(r'\s+')).first}',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Encuentra un médico y elige el horario que te convenga.',
                      style: TextStyle(color: Color(0xFFE6F1F9)),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.navy,
                      ),
                      onPressed: () => model.navigate(1),
                      icon: const Icon(Icons.event_available_outlined),
                      label: const Text('Reservar cita'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => model.navigate(2),
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: const Text('Mis citas'),
            ),
            OutlinedButton.icon(
              onPressed: () => model.navigate(2, showHistory: true),
              icon: const Icon(Icons.history_rounded, size: 18),
              label: const Text('Historial'),
            ),
            OutlinedButton.icon(
              onPressed: () => model.navigate(3),
              icon: const Icon(Icons.person_outline, size: 18),
              label: const Text('Mi perfil'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        PatientHeading(
          'Próximas citas',
          action: 'Ver todas',
          onPressed: () => model.navigate(2),
        ),
        const SizedBox(height: 10),
        if (model.appointmentsError case final error?)
          PatientEmpty(
            icon: Icons.cloud_off_outlined,
            title: error,
            description: 'Puedes volver a consultar tus citas.',
            action: 'Reintentar',
            onPressed: model.reload,
          )
        else if (model.appointments == null)
          const AppLoading(label: 'Consultando tus citas')
        else if (next == null)
          const PatientEmpty(
            icon: Icons.event_available_outlined,
            title: 'Tu agenda está libre',
            description: 'Tu próxima cita aparecerá aquí cuando reserves.',
          )
        else
          AppointmentCard(next, upcoming: true),
        const SizedBox(height: 24),
        PatientHeading(
          'Médicos destacados',
          action: 'Explorar',
          onPressed: () => model.navigate(1),
        ),
        const SizedBox(height: 10),
        if (model.doctorsError case final error?)
          PatientEmpty(
            icon: Icons.cloud_off_outlined,
            title: error,
            description: 'Reintenta para actualizar el directorio.',
            action: 'Reintentar',
            onPressed: model.reload,
          )
        else if (model.doctors == null)
          const AppLoading(label: 'Consultando el directorio')
        else if (featured.isEmpty)
          const PatientEmpty(
            icon: Icons.medical_services_outlined,
            title: 'Sin médicos destacados',
            description:
                'Consulta el directorio para ver los médicos disponibles.',
          )
        else
          for (final doctor in featured)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: DoctorCard(doctor, onTap: () => model.openDoctor(doctor)),
            ),
      ],
    );
  }
}
