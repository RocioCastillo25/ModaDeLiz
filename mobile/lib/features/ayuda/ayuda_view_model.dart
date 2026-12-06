import 'package:flutter/foundation.dart';

/// Tareas que explica la ayuda.
enum AyudaTopicId { search, scan, sale, transfer }

/// Un tema de la ayuda: título y pasos numerados.
class AyudaTopic {
  const AyudaTopic({required this.id, required this.title, required this.steps});

  final AyudaTopicId id;
  final String title;
  final List<String> steps;
}

/// ViewModel de la ayuda: contenido breve de las tareas principales y la
/// versión instalada. No conoce widgets.
class AyudaViewModel extends ChangeNotifier {
  AyudaViewModel({required this.version});

  /// Versión de la app (viene de `APP_VERSION` al compilar).
  final String version;

  String get versionLabel => 'Versión $version';

  static const List<AyudaTopic> _topics = [
    AyudaTopic(
      id: AyudaTopicId.search,
      title: 'Buscar una prenda',
      steps: [
        'En el inicio, toca "Buscar prendas".',
        'Escribe el nombre, la talla o el color, o elige una sucursal en los filtros.',
        'Toca una prenda para abrir su ficha, con la foto y las existencias de las 5 sucursales.',
        '"Stock bajo" o "Agotado" indican que quedan pocas piezas o ninguna.',
      ],
    ),
    AyudaTopic(
      id: AyudaTopicId.scan,
      title: 'Escanear una etiqueta',
      steps: [
        'En el inicio, toca "Escanear código". La primera vez la app pide permiso para usar la cámara; solo sirve para leer etiquetas.',
        'Apunta la cámara al código de barras de la etiqueta. La ficha se abre sola.',
        'Si aparece "prenda no encontrada", vuelve a escanear o busca la prenda a mano.',
        'Si no diste permiso a la cámara, usa "Buscar prendas".',
      ],
    ),
    AyudaTopic(
      id: AyudaTopicId.sale,
      title: 'Descontar piezas',
      steps: [
        'Abre la ficha de la prenda que vendiste.',
        'Toca "Descontar piezas" y elige la talla y el color.',
        'Escribe cuántas piezas vendiste (un número mayor que cero) y toca "Confirmar venta".',
        'Solo se descuenta de tu sucursal. Si no hay suficientes piezas, la app te dice cuántas quedan.',
      ],
    ),
    AyudaTopic(
      id: AyudaTopicId.transfer,
      title: 'Solicitar un traspaso',
      steps: [
        'Abre la ficha de la prenda y toca "Solicitar traspaso".',
        'Elige la sucursal que tiene las piezas, la talla, el color y cuántas necesitas.',
        'Envía la solicitud. Puedes ver su estado en "Mis solicitudes".',
        'Cuando cambie de estado, te llega un aviso en la campana del inicio.',
      ],
    ),
  ];

  List<AyudaTopic> get topics => _topics;

  int? _expandedIndex;

  /// Tema abierto, o `null` si todos están cerrados.
  int? get expandedIndex => _expandedIndex;

  /// Abre el tema (cerrando el anterior) o lo cierra si ya estaba abierto.
  void toggle(int index) {
    if (index < 0 || index >= _topics.length) return;
    _expandedIndex = _expandedIndex == index ? null : index;
    notifyListeners();
  }
}
