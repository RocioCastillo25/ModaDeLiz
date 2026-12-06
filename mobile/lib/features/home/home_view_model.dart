import 'package:flutter/foundation.dart';

import '../../data/models/app_role.dart';
import '../auth/session_view_model.dart';

/// Secciones de la pantalla principal.
enum HomeSectionId { search, scanner, transfers, branchTransfers, help }

/// Acceso a una sección de la pantalla principal.
class HomeSection {
  const HomeSection({
    required this.id,
    required this.title,
    required this.enabled,
    this.hint,
  });

  final HomeSectionId id;
  final String title;
  final bool enabled;

  /// Leyenda cuando la sección aún no está disponible.
  final String? hint;
}

/// ViewModel de la pantalla principal. No conoce widgets.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._session) {
    _session.addListener(notifyListeners);
  }

  final SessionViewModel _session;

  String get userName => _session.session?.user.name ?? '';
  String get roleLabel => _session.session?.user.role.label ?? '';
  String get branchName => _session.session?.user.branch?.name ?? 'Sin sucursal';

  /// Búsqueda y escáner (Sprint 2) y "Mis solicitudes" de traspasos (Sprint 3).
  /// El gerente además ve los traspasos de su sucursal, en solo lectura.
  List<HomeSection> get sections => [
    const HomeSection(
      id: HomeSectionId.search,
      title: 'Buscar prendas',
      enabled: true,
    ),
    const HomeSection(
      id: HomeSectionId.scanner,
      title: 'Escanear código',
      enabled: true,
    ),
    const HomeSection(
      id: HomeSectionId.transfers,
      title: 'Mis solicitudes',
      enabled: true,
    ),
    if (_session.session?.user.role == AppRole.manager)
      const HomeSection(
        id: HomeSectionId.branchTransfers,
        title: 'Traspasos de mi sucursal',
        enabled: true,
      ),
    const HomeSection(id: HomeSectionId.help, title: 'Ayuda', enabled: true),
  ];

  /// Cierra la sesión del usuario.
  Future<void> logout() => _session.logout();

  /// Devuelve `true` una sola vez si hay un aviso de falta de permisos (403).
  bool takeForbiddenNotice() => _session.takeForbiddenNotice();

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    super.dispose();
  }
}
