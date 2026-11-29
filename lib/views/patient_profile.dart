import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/form_validators.dart';
import '../models/user.dart';
import '../viewmodels/patient_viewmodel.dart';
import '../viewmodels/session_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_status.dart';
import '../widgets/app_text_field.dart';
import '../widgets/patient_components.dart';

class PatientProfile extends StatefulWidget {
  const PatientProfile({super.key, required this.user});

  final ClinicUser user;

  @override
  State<PatientProfile> createState() => _PatientProfileState();
}

class _PatientProfileState extends State<PatientProfile> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _editing = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(PatientViewModel model) async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final saved = await model.saveProfile(_name.text, _phone.text);
    if (mounted && saved) setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final model = context.watch<PatientViewModel>();
    final session = context.watch<SessionViewModel>();
    final verified = session.account?.verified == true;
    final disabled = model.busy || session.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PatientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PatientIcon(Icons.person_outline),
              const SizedBox(height: 12),
              PatientHeading(user.name),
              const SizedBox(height: 4),
              const Text('Paciente'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    verified
                        ? Icons.verified_outlined
                        : Icons.mark_email_unread_outlined,
                    color: const Color(0xFF096F65),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      verified
                          ? 'Correo verificado'
                          : 'Correo pendiente de verificación',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PatientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PatientHeading('Datos personales'),
              const SizedBox(height: 10),
              Text(
                'Correo electrónico',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Text(user.email),
              const SizedBox(height: 12),
              if (_editing) ...[
                Form(
                  key: _form,
                  child: Column(
                    children: [
                      AppTextField(
                        label: 'Nombre completo',
                        icon: Icons.person_outline,
                        controller: _name,
                        validator: FormValidators.name,
                        keyboardType: TextInputType.name,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Teléfono',
                        icon: Icons.phone_outlined,
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        validator: (value) =>
                            PatientViewModel.validPhone(value?.trim() ?? '')
                            ? null
                            : 'Escribe un teléfono válido.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Guardar cambios',
                  onPressed: disabled ? null : () => _save(model),
                ),
                TextButton(
                  onPressed: disabled
                      ? null
                      : () => setState(() => _editing = false),
                  child: const Text('Volver a mis datos'),
                ),
              ] else ...[
                Text('Teléfono', style: Theme.of(context).textTheme.labelLarge),
                Text(
                  user.phone.isEmpty ? 'Sin teléfono registrado' : user.phone,
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Editar datos',
                  outlined: true,
                  onPressed: disabled
                      ? null
                      : () {
                          _name.text = user.name;
                          _phone.text = user.phone;
                          setState(() => _editing = true);
                        },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (session.notice case final notice?) ...[
          AppMessage(message: notice, isError: session.noticeIsError),
          const SizedBox(height: 12),
        ],
        if (session.busy)
          const LinearProgressIndicator(semanticsLabel: 'Procesando solicitud'),
        if (!verified)
          TextButton(
            onPressed: disabled ? null : session.sendVerification,
            child: const Text('Reenviar verificación de correo'),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar sesión'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: disabled ? null : session.signOut,
        ),
      ],
    );
  }
}
