import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../usecases/initialize_app.dart';
import '../viewmodels/auth_form_viewmodel.dart';
import '../viewmodels/startup_viewmodel.dart';
import '../views/auth_screen.dart';
import '../views/startup_screen.dart';
import 'app_routes.dart';
import 'app_theme.dart';

class MediCitasApp extends StatelessWidget {
  const MediCitasApp({super.key, required this.initializeApp});

  final InitializeApp initializeApp;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StartupViewModel(initializeApp)..start(),
      child: MaterialApp(
        title: 'MediCitas',
        debugShowCheckedModeBanner: false,
        locale: const Locale('es', 'MX'),
        supportedLocales: const [Locale('es', 'MX')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.light,
        home: const StartupScreen(),
        routes: {
          AppRoutes.signIn: (_) => _authScreen(AuthMode.signIn),
          AppRoutes.register: (_) => _authScreen(AuthMode.register),
          AppRoutes.resetPassword: (_) => _authScreen(AuthMode.resetPassword),
        },
      ),
    );
  }

  Widget _authScreen(AuthMode mode) => ChangeNotifierProvider(
    create: (_) => AuthFormViewModel(),
    child: AuthScreen(mode: mode),
  );
}
