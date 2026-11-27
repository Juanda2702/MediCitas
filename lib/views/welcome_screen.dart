import 'package:flutter/material.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_panel.dart';
import '../widgets/app_status.dart';
import '../widgets/screen_content.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: ScreenContent(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFD8F2EE),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(14),
                        child: Icon(
                          Icons.medical_services_outlined,
                          color: Color(0xFF096D63),
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        'MediCitas',
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'El portal de citas de tu clínica.',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: const Color(0xFFE3EDF6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Te damos la bienvenida',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (message case final error?) ...[
                    AppMessage(message: error, isError: true),
                    const SizedBox(height: 12),
                  ],
                  AppButton(
                    label: 'Iniciar sesión',
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.signIn),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Crear cuenta',
                    outlined: true,
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.register),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
