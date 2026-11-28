import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_routes.dart';
import '../models/user.dart';
import '../viewmodels/auth_form_viewmodel.dart';
import '../viewmodels/session_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_panel.dart';
import '../widgets/app_status.dart';
import '../widgets/screen_content.dart';
import 'auth_screen.dart';
import 'role_home_screen.dart';
import 'patient_shell.dart';
import 'welcome_screen.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<SessionViewModel>();
    final account = model.account;
    if (!model.initialized) {
      return const Scaffold(
        body: ScreenContent(child: AppLoading(label: 'Consultando tu sesión')),
      );
    }

    if (account == null) {
      return const _GuestNavigator();
    }

    final profile = model.profile;
    final verified = account.verified && !model.refreshingAccount;
    if (verified && profile != null && model.profileError == null) {
      if (profile.role == UserRole.paciente) {
        return PatientShell(key: ValueKey(profile.id), user: profile);
      }
      return RoleHomeScreen(key: ValueKey((profile.id, profile.role)));
    }

    final profileError = model.profileError;
    final verifying = !verified && profile != null && profileError == null;
    return Scaffold(
      appBar: AppBar(title: const Text('MediCitas')),
      body: ScreenContent(
        child: AppPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (model.loadingProfile)
                const AppLoading(label: 'Consultando tu perfil')
              else ...[
                Text(
                  verifying ? 'Verifica tu correo' : 'Acceso denegado',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                if (profileError != null)
                  AppMessage(message: profileError, isError: true),
                if (verifying)
                  Text(
                    'Abre el enlace de verificación enviado a ${account.email}.',
                  ),
                if (model.notice case final notice?) ...[
                  const SizedBox(height: 12),
                  AppMessage(message: notice, isError: model.noticeIsError),
                ],
                const SizedBox(height: 16),
                if (verifying) ...[
                  AppButton(
                    label: 'Ya verifiqué mi correo',
                    onPressed: model.busy ? null : model.refreshAccount,
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    label: 'Reenviar correo',
                    outlined: true,
                    onPressed: model.busy ? null : model.sendVerification,
                  ),
                ] else
                  AppButton(
                    label: 'Reintentar consulta',
                    onPressed: model.busy ? null : model.retryProfile,
                  ),
              ],
              if (model.busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(
                  semanticsLabel: 'Procesando solicitud',
                ),
              ],
              const SizedBox(height: 16),
              AppButton(
                label: 'Cerrar sesión',
                outlined: true,
                onPressed: model.busy ? null : model.signOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestNavigator extends StatefulWidget {
  const _GuestNavigator();

  @override
  State<_GuestNavigator> createState() => _GuestNavigatorState();
}

class _GuestNavigatorState extends State<_GuestNavigator> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler<void>(
      onPopWithResult: (_) => _navigator.currentState?.maybePop(),
      child: Navigator(
        key: _navigator,
        onGenerateRoute: (settings) {
          final mode = switch (settings.name) {
            AppRoutes.signIn => AuthMode.signIn,
            AppRoutes.register => AuthMode.register,
            AppRoutes.resetPassword => AuthMode.resetPassword,
            _ => null,
          };
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (context) {
              if (mode != null) {
                return ChangeNotifierProvider(
                  create: (context) =>
                      AuthFormViewModel(context.read<SessionViewModel>()),
                  child: AuthScreen(mode: mode),
                );
              }
              final model = context.watch<SessionViewModel>();
              return WelcomeScreen(
                message:
                    model.authError ??
                    (model.noticeIsError ? model.notice : null),
              );
            },
          );
        },
      ),
    );
  }
}
