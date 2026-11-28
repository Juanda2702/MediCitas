import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/user.dart';
import '../repositories/patient_repository.dart';
import '../viewmodels/patient_viewmodel.dart';
import '../widgets/app_status.dart';
import 'patient_appointments.dart';
import 'patient_doctors.dart';
import 'patient_home.dart';
import 'patient_profile.dart';

class PatientShell extends StatelessWidget {
  const PatientShell({super.key, required this.user});

  final ClinicUser user;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) =>
        PatientViewModel(context.read<PatientRepository>(), user.id),
    child: _PatientScaffold(user: user),
  );
}

class _PatientScaffold extends StatelessWidget {
  const _PatientScaffold({required this.user});

  final ClinicUser user;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PatientViewModel>();
    final hasDetail = model.doctor != null;
    final title = ['MediCitas', 'Médicos', 'Mis citas', 'Mi perfil'][model.tab];
    final body = switch (model.tab) {
      0 => PatientHome(user: user),
      1 =>
        hasDetail
            ? DoctorDetail(doctor: model.doctor!)
            : const PatientDoctors(),
      2 => const PatientAppointments(),
      _ => PatientProfile(user: user),
    };
    return PopScope(
      canPop: model.tab == 0 && !model.busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !model.busy) model.navigate(hasDetail ? 1 : 0);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 66,
          leading: hasDetail
              ? IconButton(
                  icon: const BackButtonIcon(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: model.busy ? null : () => model.navigate(1),
                )
              : null,
          title: Row(
            children: [
              if (model.tab == 0) ...[
                const Icon(
                  Icons.medical_services_rounded,
                  color: Color(0xFF096F65),
                  size: 23,
                ),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  hasDetail ? 'Detalle del médico' : title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (model.busy)
                const LinearProgressIndicator(
                  semanticsLabel: 'Guardando cambios',
                ),
              if (model.message case final message?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: AppMessage(
                      message: message,
                      isError: model.messageIsError,
                    ),
                  ),
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      key: ValueKey((
                        model.tab,
                        model.doctor?.id,
                        model.history,
                      )),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
                      children: [body],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppTheme.border)),
          ),
          child: NavigationBar(
            height: 70,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor: const Color(0xFFDAEEE9),
            selectedIndex: model.tab,
            onDestinationSelected: model.busy ? null : model.navigate,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon: Icon(Icons.medical_services_outlined),
                selectedIcon: Icon(Icons.medical_services_rounded),
                label: 'Médicos',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_today_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: 'Citas',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Perfil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
