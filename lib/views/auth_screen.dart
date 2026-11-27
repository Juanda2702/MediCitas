import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_routes.dart';
import '../core/form_validators.dart';
import '../viewmodels/auth_form_viewmodel.dart';
import '../viewmodels/session_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_panel.dart';
import '../widgets/app_status.dart';
import '../widgets/app_text_field.dart';
import '../widgets/screen_content.dart';

extension on AuthMode {
  String get title => switch (this) {
    AuthMode.signIn => 'Iniciar sesión',
    AuthMode.register => 'Crear cuenta',
    AuthMode.resetPassword => 'Recuperar contraseña',
  };

  String get description => switch (this) {
    AuthMode.signIn => 'Ingresa el correo y la contraseña de tu cuenta.',
    AuthMode.register => 'Completa tus datos para registrarte en MediCitas.',
    AuthMode.resetPassword =>
      'Ingresa el correo electrónico asociado a tu cuenta.',
  };

  String get action =>
      this == AuthMode.resetPassword ? 'Solicitar recuperación' : title;

  IconData get icon => switch (this) {
    AuthMode.signIn => Icons.lock_outline,
    AuthMode.register => Icons.person_add_alt_1_outlined,
    AuthMode.resetPassword => Icons.mark_email_read_outlined,
  };
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.mode});

  final AuthMode mode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    if (context.read<SessionViewModel>().busy) return;
    final form = context.read<AuthFormViewModel>();
    form.markSubmitted();
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    form.submit(
      widget.mode,
      name: _name.text,
      email: _email.text,
      password: _password.text,
      confirmation: _confirmation.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mode = widget.mode;
    final isRegistration = mode == AuthMode.register;
    final isRecovery = mode == AuthMode.resetPassword;
    final session = context.watch<SessionViewModel>();
    final submitted = context.watch<AuthFormViewModel>().submitted;
    final message = session.notice;

    return PopScope(
      canPop: !session.busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('MediCitas')),
        body: ScreenContent(
          child: AppPanel(
            child: AutofillGroup(
              onDisposeAction: AutofillContextAction.cancel,
              child: Form(
                key: _formKey,
                autovalidateMode: submitted
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                onChanged: session.clearNotice,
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
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (isRegistration) ...[
                      AppTextField(
                        label: 'Nombre completo',
                        controller: _name,
                        icon: Icons.person_outline,
                        validator: FormValidators.name,
                        keyboardType: TextInputType.name,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                      ),
                      const SizedBox(height: 16),
                    ],
                    AppTextField(
                      label: 'Correo electrónico',
                      controller: _email,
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
                        controller: _confirmation,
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
                          onPressed: session.busy
                              ? null
                              : () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.resetPassword,
                                ),
                          child: const Text('¿Olvidaste tu contraseña?'),
                        ),
                      )
                    else
                      const SizedBox(height: 24),
                    AppButton(
                      label: mode.action,
                      onPressed: session.busy ? null : _submit,
                    ),
                    if (session.busy) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(
                        semanticsLabel: 'Procesando solicitud',
                      ),
                    ],
                    if (message != null) ...[
                      const SizedBox(height: 16),
                      AppMessage(
                        message: message,
                        isError: session.noticeIsError,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
