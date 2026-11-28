import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/patient_repository.dart';
import '../usecases/initialize_app.dart';
import '../viewmodels/startup_viewmodel.dart';
import '../views/startup_screen.dart';
import 'app_theme.dart';

class MediCitasApp extends StatelessWidget {
  const MediCitasApp({
    super.key,
    required this.initializeApp,
    required this.auth,
    required this.profiles,
    required this.patient,
  });

  final InitializeApp initializeApp;
  final AuthRepository auth;
  final ProfileRepository profiles;
  final PatientRepository patient;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: auth),
        Provider<ProfileRepository>.value(value: profiles),
        Provider<PatientRepository>.value(value: patient),
        ChangeNotifierProvider(
          create: (_) => StartupViewModel(initializeApp)..start(),
        ),
      ],
      child: MaterialApp(
        title: 'MediCitas',
        debugShowCheckedModeBanner: false,
        locale: const Locale('es', 'MX'),
        supportedLocales: const [Locale('es', 'MX')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.light,
        home: const StartupScreen(),
      ),
    );
  }
}
