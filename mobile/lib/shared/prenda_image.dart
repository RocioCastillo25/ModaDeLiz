import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Foto de una prenda. Si no hay foto, mientras carga o si falla, muestra una
/// imagen de marcador de posición.
class PrendaImage extends StatelessWidget {
  const PrendaImage({
    super.key,
    required this.url,
    this.size = 64,
    this.radius = 14,
    this.width,
  });

  final String? url;

  /// Alto de la foto (y ancho, si no se indica otro).
  final double size;

  /// Ancho de la foto; `double.infinity` la extiende a todo el espacio.
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final placeholder = Container(
      width: w,
      height: size,
      color: AppColors.pinkSoft.withValues(alpha: 0.35),
      child: Icon(
        Icons.checkroom_rounded,
        size: size * 0.5,
        color: AppColors.pink,
      ),
    );
    final address = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: w,
        height: size,
        child: (address == null || address.isEmpty)
            ? placeholder
            // La prenda se ve completa, sin recortes; el fondo rellena lo que
            // sobra a los lados cuando el recuadro es más ancho que la foto.
            : ColoredBox(
                color: AppColors.pinkSoft.withValues(alpha: 0.35),
                child: Image.network(
                  address,
                  width: w,
                  height: size,
                  fit: BoxFit.contain,
                  // Hasta que llega el primer cuadro (incluso antes del primer
                  // byte, con conexión lenta) se ve el marcador, no un hueco.
                  frameBuilder: (context, child, frame, loadedSynchronously) =>
                      (loadedSynchronously || frame != null)
                          ? child
                          : placeholder,
                  errorBuilder: (context, error, stack) => placeholder,
                ),
              ),
      ),
    );
  }
}
