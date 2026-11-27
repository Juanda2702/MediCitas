import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import '../viewmodels/session_viewmodel.dart';
import '../viewmodels/startup_viewmodel.dart';
import '../widgets/app_button.dart';
import '../widgets/app_panel.dart';
import '../widgets/app_status.dart';
import '../widgets/screen_content.dart';
import 'session_screen.dart';

class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<StartupViewModel>();
    if (model.status == StartupStatus.ready) {
      return ChangeNotifierProvider(
        create: (context) => SessionViewModel(
          context.read<AuthRepository>(),
          context.read<ProfileRepository>(),
        ),
        child: const SessionScreen(),
      );
    }

    final error = model.error;
    return Scaffold(
      body: ScreenContent(
        child: error == null
            ? const AppLoading(label: 'Iniciando MediCitas')
            : AppPanel(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppMessage(message: error, isError: true),
                    const SizedBox(height: 16),
                    AppButton(label: 'Reintentar', onPressed: model.start),
                  ],
                ),
              ),
      ),
    );
  }
}
