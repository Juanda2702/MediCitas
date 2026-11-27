import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_routes.dart';
import '../core/form_validators.dart';
import '../viewmodels/auth_form_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_panel.dart';
import '../widgets/app_status.dart';
import '../widgets/app_text_field.dart';
import '../widgets/screen_content.dart';

enum AuthMode {
  signIn(
    'Iniciar sesión',
    'Ingresa el correo y la contraseña de tu cuenta.',
    'Iniciar sesión',
    'El inicio de sesión aún no está disponible.',
    Icons.lock_outline,
  ),
  register(
    'Crear cuenta',
    'Completa tus datos para registrarte en MediCitas.',
    'Crear cuenta',
    'La creación de cuentas aún no está disponible.',
    Icons.person_add_alt_1_outlined,
  ),
  resetPassword(
    'Recuperar contraseña',
    'Ingresa el correo electrónico asociado a tu cuenta.',
    'Solicitar recuperación',
    'El envío de correos de recuperación aún no está disponible.',
    Icons.mark_email_read_outlined,
  );

  const AuthMode(
    this.title,
    this.description,
    this.action,
    this.unavailable,
    this.icon,
  );

  final String title;
  final String description;
  final String action;
  final String unavailable;
  final IconData icon;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.mode});

  final AuthMode mode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_submitted) setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthFormViewModel>().showUnavailable(widget.mode.unavailable);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mode = widget.mode;
    final isRegistration = mode == AuthMode.register;
    final isRecovery = mode == AuthMode.resetPassword;
    final message = context.select((AuthFormViewModel model) => model.message);

    return Scaffold(
      appBar: AppBar(title: const Text('MediCitas')),
      body: ScreenContent(
        child: AppPanel(
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Form(
              key: _formKey,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              onChanged: context.read<AuthFormViewModel>().clearMessage,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(
                      mode.icon,
                      color: theme.colorScheme.primary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: Text(
                      mode.title,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mode.description,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  if (isRegistration) ...[
                    const AppTextField(
                      label: 'Nombre completo',
                      icon: Icons.person_outline,
                      validator: FormValidators.name,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: [AutofillHints.name],
                    ),
                    const SizedBox(height: 16),
                  ],
                  AppTextField(
                    label: 'Correo electrónico',
                    icon: Icons.mail_outline,
                    validator: FormValidators.email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: isRecovery
                        ? TextInputAction.done
                        : TextInputAction.next,
                    onSubmitted: isRecovery ? (_) => _submit() : null,
                  ),
                  if (!isRecovery) ...[
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Contraseña',
                      icon: Icons.lock_outline,
                      controller: _password,
                      isPassword: true,
                      helperText: isRegistration
                          ? 'Al menos 8 caracteres'
                          : null,
                      validator: (value) => FormValidators.password(
                        value,
                        isRegistration: isRegistration,
                      ),
                      autofillHints: [
                        isRegistration
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      textInputAction: isRegistration
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: isRegistration ? null : (_) => _submit(),
                    ),
                  ],
                  if (isRegistration) ...[
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Confirmar contraseña',
                      icon: Icons.lock_outline,
                      isPassword: true,
                      validator: (value) =>
                          FormValidators.confirmation(value, _password.text),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                  if (mode == AuthMode.signIn)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRoutes.resetPassword,
                        ),
                        child: const Text('¿Olvidaste tu contraseña?'),
                      ),
                    )
                  else
                    const SizedBox(height: 24),
                  AppButton(label: mode.action, onPressed: _submit),
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    AppMessage(message: message),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
