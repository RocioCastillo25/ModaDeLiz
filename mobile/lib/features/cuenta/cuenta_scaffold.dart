import 'package:flutter/material.dart';

import '../../shared/gradient_background.dart';

/// Marco común de las pantallas de cuenta: fondo, título y botón de volver.
class CuentaScaffold extends StatelessWidget {
  const CuentaScaffold({
    super.key,
    required this.title,
    required this.child,
    this.onBack,
  });

  final String title;
  final Widget child;

  /// Si es `null`, no se muestra el botón de volver (por ejemplo, en el cambio obligatorio).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (onBack != null)
                          IconButton(
                            tooltip: 'Volver',
                            onPressed: onBack,
                            icon: const Icon(Icons.arrow_back),
                          )
                        else
                          const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    child,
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
