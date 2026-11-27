import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user.dart';
import '../viewmodels/session_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_panel.dart';
import '../widgets/app_status.dart';
import '../widgets/screen_content.dart';

class RoleHomeScreen extends StatelessWidget {
  const RoleHomeScreen({super.key, required this.user});

  final ClinicUser user;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final admin = user.role == UserRole.administrador;
    final entries = admin
        ? const [
            ('Gestión de médicos', Icons.medical_services_outlined),
            ('Gestión de horarios', Icons.schedule_outlined),
            ('Gestión de citas', Icons.calendar_month_outlined),
            ('Gestión de usuarios', Icons.group_outlined),
          ]
        : const [
            ('Reservar cita', Icons.event_available_outlined),
            ('Mis citas', Icons.calendar_month_outlined),
            ('Historial', Icons.history),
            ('Perfil', Icons.person_outline),
          ];
    return Scaffold(
      appBar: AppBar(title: const Text('MediCitas')),
      body: ScreenContent(
        child: AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  admin ? 'Panel de administración' : 'Hola, ${user.name}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 16),
              Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    for (final (label, icon) in entries)
                      ExpansionTile(
                        leading: Icon(icon),
                        title: Text(label),
                        children: const [
                          ListTile(title: Text('Módulo pendiente')),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (session.busy)
                const LinearProgressIndicator(
                  semanticsLabel: 'Cerrando sesión',
                ),
              if (session.noticeIsError && session.notice != null)
                AppMessage(message: session.notice!, isError: true),
              AppButton(
                label: 'Cerrar sesión',
                outlined: true,
                onPressed: session.busy ? null : session.signOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
