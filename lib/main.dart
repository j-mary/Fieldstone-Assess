import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'core/background_sync.dart';
import 'presentation/app_controller.dart';
import 'presentation/screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureBackgroundSync();
  runApp(AssessmentSyncApp(controller: AppController()));
}

class AssessmentSyncApp extends StatelessWidget {
  const AssessmentSyncApp({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fieldstone Assess',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: LoginScreen(controller: controller),
    );
  }
}
