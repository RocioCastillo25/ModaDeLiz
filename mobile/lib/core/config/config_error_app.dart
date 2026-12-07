import 'package:flutter/material.dart';

import '../../shared/error_message.dart';
import '../../shared/gradient_background.dart';
import '../theme/app_theme.dart';

/// Pantalla que reemplaza a la app cuando la compilación está mal configurada
/// (por ejemplo, sin la dirección del sistema). Evita arrancar a medias o con
/// datos de ejemplo por error.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CheckLizz',
      theme: AppTheme.light,
      home: Scaffold(
        body: GradientBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ErrorMessage(
                  message: '$message Avisa al equipo para instalar de nuevo la app.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
