import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicitas/core/app_failure.dart';
import 'package:medicitas/core/medicitas_app.dart';
import 'package:medicitas/models/auth_account.dart';
import 'package:medicitas/models/doctor.dart';
import 'package:medicitas/models/schedule.dart';
import 'package:medicitas/widgets/patient_components.dart';
import 'package:medicitas/models/user.dart';

import 'auth_fakes.dart';

import 'package:medicitas/models/admin_record.dart';
import 'package:medicitas/repositories/admin_repository.dart';

import 'patient_fake.dart';

import 'package:medicitas/repositories/startup_repository.dart';
import 'package:medicitas/usecases/initialize_app.dart';

class EmptyAdmin implements AdminRepository {
  @override
  Stream<List<AdminRecord>> watch(
    AdminCollection collection, {
    String? doctor,
  }) => Stream.value([]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class LayoutAdmin extends EmptyAdmin {
  static const doctor =
      'Profesional de prueba con nombre y apellidos extensos para comprobar la distribución';
  static const patient =
      'Paciente de prueba con nombre completo de varias líneas';
  @override
  Stream<List<AdminRecord>> watch(
    AdminCollection collection, {
    String? doctor,
  }) {
    final start = DateTime(2032, 9, 29, 17);
    return Stream.value([
      switch (collection) {
        AdminCollection.medicos => const AdminRecord('m', {
          'nombre': LayoutAdmin.doctor,
          'especialidad': 'Especialidad de prueba con una descripción extensa',
          'activo': true,
        }),
        AdminCollection.usuarios => const AdminRecord('p', {
          'nombre': patient,
          'correo': 'direccion.de.prueba.muy.larga@example.test',
          'activo': true,
        }),
        AdminCollection.horarios => AdminRecord('h', {
          'fecha': start,
          'fin': start.add(const Duration(hours: 1)),
          'citaId': null,
        }),
        AdminCollection.citas => AdminRecord('c', {
          'pacienteNombre': patient,
          'medicoId': 'm',
          'medicoNombre': LayoutAdmin.doctor,
          'especialidad': 'Consulta de prueba',
          'estado': 'reservada',
          'fecha': start,
          'fin': start.add(const Duration(hours: 1)),
        }),
      },
    ]);
  }

  @override
  Future<void> setActive(String patient, bool active) async {}
}

class _TestStartupRepository implements StartupRepository {
  _TestStartupRepository({this.failFirst = false});

  final bool failFirst;
  int attempts = 0;

  @override
  Future<void> initialize() async {
    attempts++;
    if (failFirst && attempts == 1) {
      throw const AppFailure('No pudimos iniciar MediCitas.');
    }
  }
}

Future<void> _openApp(
  WidgetTester tester, {
  _TestStartupRepository? repository,
  AdminRepository? admin,
  TestAuth? auth,
  TestProfiles? profiles,
  TestPatientRepository? patient,
}) async {
  final authentication = auth ?? TestAuth();
  final userProfiles = profiles ?? TestProfiles();
  final patientRepository = patient ?? TestPatientRepository();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await authentication.changes.close();
    await userProfiles.changes.close();
    await patientRepository.close();
  });
  await tester.pumpWidget(
    MediCitasApp(
      auth: authentication,
      admin: admin ?? EmptyAdmin(),
      patient: patientRepository,
      profiles: userProfiles,
      initializeApp: InitializeApp(repository ?? _TestStartupRepository()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Bienvenida y recuperación de contraseña con validación local', (
    tester,
  ) async {
    await _openApp(tester);
    expect(find.text('Te damos la bienvenida'), findsOneWidget);
    await _tapButton(tester, 'Iniciar sesión');
    await _tapButton(tester, 'Iniciar sesión');
    expect(find.text('Escribe tu correo electrónico.'), findsOneWidget);
    expect(find.text('Escribe tu contraseña.'), findsOneWidget);

    await tester.tap(find.text('¿Olvidaste tu contraseña?'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar contraseña'), findsOneWidget);
    final email = find.byType(TextFormField);
    await tester.enterText(email, 'correo');
    await _tapButton(tester, 'Solicitar recuperación');
    expect(find.text('Escribe un correo válido.'), findsOneWidget);
    await tester.enterText(email, 'persona@example.com');
    await _tapButton(tester, 'Solicitar recuperación');
    expect(
      find.text(
        'Si existe una cuenta con ese correo, recibirás un enlace de recuperación.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Registro adaptable y confirmación de contraseña', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _openApp(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Crear cuenta'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Persona de prueba');
    await tester.enterText(fields.at(1), 'persona@example.com');
    await tester.ensureVisible(fields.at(2));
    await tester.enterText(fields.at(2), 'ejemplo123');
    await tester.ensureVisible(fields.at(3));
    await tester.enterText(fields.at(3), 'diferente');
    await _tapButton(tester, 'Crear cuenta');
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

    await tester.enterText(fields.at(3), 'ejemplo123');
    await _tapButton(tester, 'Crear cuenta');
    expect(find.text('Verifica tu correo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Error de inicio y reintento', (tester) async {
    final repository = _TestStartupRepository(failFirst: true);
    await _openApp(tester, repository: repository);
    expect(find.text('No pudimos iniciar MediCitas.'), findsOneWidget);
    await _tapButton(tester, 'Reintentar');
    expect(repository.attempts, 2);
    expect(find.text('Te damos la bienvenida'), findsOneWidget);
  });

  const account = AuthAccount(
    'test-uid',
    'persona@example.com',
    verified: true,
  );

  testWidgets(
    'Paciente verificado, cambio de estado del perfil y cierre de sesión',
    (tester) async {
      final profiles = TestProfiles(profile: testProfile(account));
      await _openApp(
        tester,
        auth: TestAuth(account: account),
        profiles: profiles,
      );
      expect(find.text('Hola, Persona'), findsOneWidget);
      expect(find.text('Reservar cita'), findsOneWidget);
      profiles.changes.add(testProfile(account, active: false));
      await tester.pumpAndSettle();
      expect(find.text('Tu perfil está deshabilitado.'), findsOneWidget);
      expect(find.text('Reservar cita'), findsNothing);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Te damos la bienvenida'), findsOneWidget);
    },
  );

  testWidgets(
    'Administrador verificado accede al directorio y al formulario de alta',
    (tester) async {
      await _openApp(
        tester,
        auth: TestAuth(account: account),
        profiles: TestProfiles(
          profile: testProfile(account, role: UserRole.administrador),
        ),
      );
      expect(find.text('Panel de administración'), findsOneWidget);
      await tester.ensureVisible(find.text('Gestión de médicos'));
      await tester.pump();
      await tester.tap(find.text('Gestión de médicos'));
      await tester.pumpAndSettle();
      expect(find.text('Registrar médico'), findsOneWidget);
      await tester.tap(find.text('Registrar médico'));
      await tester.pumpAndSettle();
      expect(find.text('Guardar médico'), findsOneWidget);
      final save = find.widgetWithText(FilledButton, 'Guardar médico');
      await tester.ensureVisible(save);
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Campo obligatorio.'), findsNWidgets(2));
      expect(find.text('Reservar cita'), findsNothing);
    },
  );

  testWidgets('Perfil inexistente o con rol desconocido bloquea el acceso', (
    tester,
  ) async {
    final profiles = TestProfiles();
    await _openApp(
      tester,
      auth: TestAuth(account: account),
      profiles: profiles,
    );
    expect(
      find.text('Tu cuenta no tiene un perfil. Contacta a la clínica.'),
      findsOneWidget,
    );
    profiles.changes.addError(
      const AppFailure('Tu perfil tiene un rol desconocido.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tu perfil tiene un rol desconocido.'), findsOneWidget);
    expect(find.text('Acceso denegado'), findsOneWidget);
  });

  testWidgets('Activar la verificación de correo habilita el panel', (
    tester,
  ) async {
    const unverified = AuthAccount(
      'test-uid',
      'persona@example.com',
      verified: false,
    );
    await _openApp(
      tester,
      auth: TestAuth(account: unverified),
      profiles: TestProfiles(profile: testProfile(unverified)),
    );
    expect(find.text('Verifica tu correo'), findsOneWidget);
    expect(find.text('Reservar cita'), findsNothing);
    await _tapButton(tester, 'Ya verifiqué mi correo');
    expect(find.text('Hola, Persona'), findsOneWidget);
  });

  testWidgets('Muestra un error de credenciales y permanece en el formulario', (
    tester,
  ) async {
    final auth = TestAuth()
      ..signInError = const AppFailure(
        'El correo o la contraseña son incorrectos.',
      );
    await _openApp(tester, auth: auth);
    await _tapButton(tester, 'Iniciar sesión');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'persona@example.com');
    await tester.enterText(fields.at(1), 'ejemplo123');
    await _tapButton(tester, 'Iniciar sesión');
    expect(
      find.text('El correo o la contraseña son incorrectos.'),
      findsOneWidget,
    );
  });
  testWidgets('Un registro incompleto muestra el bloqueo del perfil', (
    tester,
  ) async {
    final auth = TestAuth();
    final profiles = TestProfiles()
      ..writeError = const AppFailure('Error de prueba');
    await _openApp(tester, auth: auth, profiles: profiles);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Crear cuenta'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Persona de prueba');
    await tester.enterText(fields.at(1), 'persona@example.com');
    await tester.ensureVisible(fields.at(2));
    await tester.enterText(fields.at(2), 'ejemplo123');
    await tester.ensureVisible(fields.at(3));
    await tester.enterText(fields.at(3), 'ejemplo123');
    await _tapButton(tester, 'Crear cuenta');
    expect(find.text('Acceso denegado'), findsOneWidget);
    expect(
      find.textContaining('no pudimos confirmar el perfil'),
      findsOneWidget,
    );
    expect(find.text('Verifica tu correo'), findsNothing);
    expect(auth.verificationCount, 0);
  });
  testWidgets('Navega entre secciones y muestra estados vacíos en móvil', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _openApp(
      tester,
      auth: TestAuth(account: account),
      profiles: TestProfiles(profile: testProfile(account)),
    );
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Tu agenda está libre'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Médicos'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay médicos disponibles'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Citas'));
    await tester.pumpAndSettle();
    expect(find.text('No tienes citas próximas'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Historial'));
    await tester.pumpAndSettle();
    expect(find.text('Tu historial está vacío'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Correo verificado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Busca por especialidad, reserva, cancela y consulta el historial',
    (tester) async {
      const doctor = Doctor(
        id: 'doctor-prueba',
        name: 'Profesional de prueba',
        specialty: 'Atención general',
        featured: true,
      );
      final starts = DateTime.now().add(const Duration(days: 2));
      final slot = Schedule(
        id: 'horario-prueba',
        doctorId: doctor.id,
        startsAt: starts,
        endsAt: starts.add(const Duration(minutes: 30)),
      );
      final repository = TestPatientRepository(
        doctors: [doctor],
        schedules: [slot],
      );
      await _openApp(
        tester,
        auth: TestAuth(account: account),
        profiles: TestProfiles(profile: testProfile(account)),
        patient: repository,
      );

      await _tapButton(tester, 'Reservar cita');
      await tester.enterText(find.byType(TextFormField), 'atencion');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, doctor.specialty));
      await tester.pumpAndSettle();
      await tester.tap(find.text(doctor.name));
      await tester.pumpAndSettle();
      expect(find.text('Horarios disponibles'), findsOneWidget);
      final hour = find.widgetWithText(ChoiceChip, patientHour(starts));
      await tester.ensureVisible(hour);
      await tester.pump();
      await tester.tap(hour);
      await tester.pumpAndSettle();
      await _tapButton(tester, 'Reservar cita');
      await _tapButton(tester, 'Confirmar cita');
      expect(find.text('Tu cita quedó reservada.'), findsOneWidget);
      expect(find.text('Reservada'), findsOneWidget);

      final cancel = find.widgetWithText(TextButton, 'Cancelar cita');
      await tester.ensureVisible(cancel);
      await tester.pump();
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(find.text('Conservar cita'), findsOneWidget);
      await _tapButton(tester, 'Confirmar cancelación');
      expect(find.text('Tu cita fue cancelada.'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Historial'));
      await tester.pumpAndSettle();
      expect(find.text('Citas canceladas'), findsOneWidget);
      expect(find.text('Cancelada'), findsOneWidget);
    },
  );

  for (final (size, scale) in [
    (const Size(320, 568), 1.6),
    (const Size(1080 / 2.625, 2400 / 2.625), 1.0),
  ]) {
    testWidgets(
      'Distribución administrativa en ${size.width.toStringAsFixed(0)} dp con escala $scale',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() async {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          await tester.binding.setSurfaceSize(null);
        });
        await _openApp(
          tester,
          admin: LayoutAdmin(),
          auth: TestAuth(account: account),
          profiles: TestProfiles(
            profile: testProfile(account, role: UserRole.administrador),
          ),
        );
        Future<void> tap(Finder target) async {
          if (target.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              target,
              180,
              scrollable: find.byType(Scrollable).first,
            );
          }

          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        void separated(Finder upper, Finder lower) {
          expect(
            tester.getRect(upper).bottom,
            lessThanOrEqualTo(tester.getRect(lower).top + 0.1),
          );
        }

        Future<void> back() async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }

        await tap(find.text('Gestión de médicos'));
        separated(
          find.text(LayoutAdmin.doctor),
          find.textContaining('Especialidad de prueba'),
        );
        await tap(find.text(LayoutAdmin.doctor));
        expect(find.text('Valoración (1–5, opcional)'), findsOneWidget);
        await back();
        await tap(find.text('Gestión de horarios'));
        await tap(find.byTooltip('Seleccionar médico'));
        await tap(
          find.widgetWithText(PopupMenuItem<String>, LayoutAdmin.doctor),
        );
        separated(
          find.text('Seleccionar médico'),
          find.text(LayoutAdmin.doctor),
        );
        await tester.scrollUntilVisible(
          find.text('Disponible'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        separated(find.text('Disponible'), find.byTooltip('Editar horario'));
        await back();
        await tap(find.text('Gestión de citas'));
        await tap(find.byTooltip('Seleccionar médico'));
        await tap(
          find.widgetWithText(PopupMenuItem<String>, LayoutAdmin.doctor),
        );
        separated(find.text(LayoutAdmin.doctor), find.text('Estado'));
        await tap(find.byTooltip('Estado'));
        await tap(find.widgetWithText(PopupMenuItem<String>, 'reservada'));
        await tap(find.text(LayoutAdmin.patient));
        expect(find.text('Cancelar cita'), findsOneWidget);
        await back();
        await tap(find.text('Gestión de usuarios'));
        separated(
          find.text(LayoutAdmin.patient),
          find.textContaining('direccion.de.prueba'),
        );
        await tap(find.byType(Switch));
        separated(
          find.text('Cambios guardados.'),
          find.text(LayoutAdmin.patient),
        );
      },
    );
  }
}
