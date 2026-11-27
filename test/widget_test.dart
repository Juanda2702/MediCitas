import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicitas/core/app_failure.dart';
import 'package:medicitas/core/medicitas_app.dart';
import 'package:medicitas/repositories/startup_repository.dart';
import 'package:medicitas/usecases/initialize_app.dart';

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
}) async {
  await tester.pumpWidget(
    MediCitasApp(
      initializeApp: InitializeApp(repository ?? _TestStartupRepository()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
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
      find.text('El envío de correos de recuperación aún no está disponible.'),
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
    expect(
      find.text('La creación de cuentas aún no está disponible.'),
      findsOneWidget,
    );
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
}
