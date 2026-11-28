import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';

String patientDate(DateTime value) =>
    DateFormat("EEEE d 'de' MMMM 'de' y", 'es_MX').format(value.toLocal());
String patientHour(DateTime value) =>
    DateFormat('HH:mm', 'es_MX').format(value.toLocal());

class PatientCard extends StatelessWidget {
  const PatientCard({super.key, required this.child, this.padding = 18});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppTheme.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x07123B5D),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class PatientHeading extends StatelessWidget {
  const PatientHeading(this.title, {super.key, this.action, this.onPressed});

  final String title;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      if (action != null)
        TextButton(onPressed: onPressed, child: Text(action!)),
    ],
  );
}

class PatientEmpty extends StatelessWidget {
  const PatientEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => PatientCard(
    padding: 22,
    child: Column(
      children: [
        PatientIcon(icon),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(
          description,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: 8),
          TextButton(onPressed: onPressed, child: Text(action!)),
        ],
      ],
    ),
  );
}

class PatientIcon extends StatelessWidget {
  const PatientIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 46,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFE5F4F1),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Icon(icon, color: const Color(0xFF096F65), size: 23),
  );
}

class DoctorAvatar extends StatelessWidget {
  const DoctorAvatar(this.doctor, {super.key, this.size = 52});

  final Doctor doctor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(doctor.photoUrl ?? '');
    final fallback = Center(
      child: Icon(
        Icons.medical_services_outlined,
        size: size * .43,
        color: AppTheme.navy,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .3),
      child: ColoredBox(
        color: const Color(0xFFE5F0F8),
        child: SizedBox(
          width: size,
          height: size,
          child: url?.scheme == 'https' && url!.hasAuthority
              ? Image.network(
                  url.toString(),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => fallback,
                )
              : fallback,
        ),
      ),
    );
  }
}

class DoctorCard extends StatelessWidget {
  const DoctorCard(this.doctor, {super.key, required this.onTap});

  final Doctor doctor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PatientCard(
    padding: 0,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              DoctorAvatar(doctor),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.name,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      doctor.specialty,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (doctor.rating case final rating?)
                      Text(
                        '★ ${NumberFormat('0.0', 'es_MX').format(rating)}',
                        semanticsLabel: 'Valoración de $rating sobre 5',
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.blue),
            ],
          ),
        ),
      ),
    ),
  );
}

class AppointmentCard extends StatelessWidget {
  const AppointmentCard(
    this.appointment, {
    super.key,
    required this.upcoming,
    this.actions,
  });

  final Appointment appointment;
  final bool upcoming;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (appointment.status) {
      AppointmentStatus.cancelada => (
        'Cancelada',
        const Color(0xFFFCECE8),
        const Color(0xFF852E25),
      ),
      AppointmentStatus.finalizada => (
        'Finalizada',
        const Color(0xFFE8F0FA),
        AppTheme.navy,
      ),
      AppointmentStatus.reservada when upcoming => (
        'Reservada',
        const Color(0xFFE1F4EF),
        const Color(0xFF08645B),
      ),
      AppointmentStatus.reservada => (
        'Pasada',
        const Color(0xFFE8F0FA),
        AppTheme.navy,
      ),
    };
    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PatientIcon(Icons.calendar_month_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.doctorName,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(appointment.specialty),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                '${patientDate(appointment.startsAt)} · ${patientHour(appointment.startsAt)}',
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (actions != null) ...[const SizedBox(height: 12), actions!],
        ],
      ),
    );
  }
}
