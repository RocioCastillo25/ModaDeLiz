import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Indicador con el número de avisos sin leer. No se muestra si no hay ninguno
/// o si todavía no se sabe cuántos hay (nunca un número inventado).
class NotificationBadge extends StatelessWidget {
  const NotificationBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final text = count > 99 ? '99+' : '$count';
    return Semantics(
      label: count == 1 ? '1 aviso sin leer' : '$count avisos sin leer',
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.danger,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
