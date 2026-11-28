import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/session_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_panel.dart';
import '../widgets/app_status.dart';
import '../widgets/screen_content.dart';

class RoleHomeScreen extends StatelessWidget {
  const RoleHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    const entries = [
      ('Gestión de médicos', Icons.medical_services_outlined),
      ('Gestión de horarios', Icons.schedule_outlined),
      ('Gestión de citas', Icons.calendar_month_outlined),
      ('Gestión de usuarios', Icons.group_outlined),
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
                  'Panel de administración',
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
