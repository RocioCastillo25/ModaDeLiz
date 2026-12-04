import '../models/app_notification.dart';
import '../models/app_role.dart';
import '../models/transfer.dart';
import '../models/user.dart';
import 'mock_catalog_repositories.dart';
import 'notificacion_repository.dart';
import 'transfer_failure.dart';
import 'traspaso_repository.dart';

/// Datos de ejemplo de traspasos y avisos, compartidos por los repositorios
/// simulados. Todo es de PRUEBA. Los identificadores de usuario y sucursal
/// coinciden con los de `MockAuthRepository` y `MockCatalogStore`.
class MockTransferStore {
  MockTransferStore({
    this.delay = const Duration(milliseconds: 300),
    this._catalog,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seed();
  }

  /// Espera simulada de la red.
  final Duration delay;
  final MockCatalogStore? _catalog;
  final DateTime Function() _clock;

  final List<Transfer> _transfers = [];
  final List<AppNotification> _notifications = [];
  int _nextTransferId = 100;
  int _nextNotificationId = 100;

  static const _ana = ('demo-1', 'Ana Pérez (prueba)');
  static const _luis = ('demo-2', 'Luis Gómez (prueba)');
  static const _rosa = ('demo-5', 'Rosa Díaz (prueba)');

  String _branchName(String id) =>
      MockCatalogStore.branches.firstWhere((b) => b.id == id).name;

  TransferLine _line(int prendaId, String size, String color, int quantity) {
    final prenda = MockCatalogStore.prendas.firstWhere((p) => p.id == prendaId);
    return TransferLine(
      prendaId: prendaId,
      barcode: prenda.barcode,
      description: prenda.description,
      size: size,
      color: color,
      quantity: quantity,
    );
  }

  void _seed() {
    final now = _clock();
    Transfer t(
      int id,
      (String, String) who,
      String origin,
      String destination,
      TransferStatus status,
      int daysAgo,
      List<TransferLine> lines, {
      String? approver,
    }) => Transfer(
      id: id,
      originBranchId: origin,
      originBranchName: _branchName(origin),
      destinationBranchId: destination,
      destinationBranchName: _branchName(destination),
      requesterId: who.$1,
      requesterName: who.$2,
      approverName: approver,
      status: status,
      requestedAt: now.subtract(Duration(days: daysAgo, hours: 2)),
      updatedAt: now.subtract(Duration(days: daysAgo)),
      lines: lines,
    );

    _transfers.addAll([
      t(1, _ana, 'branch-huauchinango', 'branch-zacatlan',
          TransferStatus.requested, 0, [_line(1, 'M', 'Rosa', 2)]),
      t(2, _ana, 'branch-xicotepec', 'branch-zacatlan',
          TransferStatus.approved, 1,
          [_line(3, '28', 'Azul', 2), _line(3, '30', 'Azul', 1)],
          approver: _luis.$2),
      t(3, _ana, 'branch-huauchinango', 'branch-zacatlan',
          TransferStatus.inTransit, 2, [_line(4, 'M', 'Azul', 1)],
          approver: _luis.$2),
      t(4, _ana, 'branch-chignahuapan', 'branch-zacatlan',
          TransferStatus.received, 4, [_line(2, 'M', 'Negro', 1)],
          approver: _rosa.$2),
      t(5, _ana, 'branch-xicotepec', 'branch-zacatlan',
          TransferStatus.rejected, 5, [_line(5, 'U', 'Rosa', 3)],
          approver: _rosa.$2),
      t(6, _luis, 'branch-zacatlan', 'branch-huauchinango',
          TransferStatus.requested, 1, [_line(1, 'M', 'Rosa', 1)]),
      t(7, _rosa, 'branch-huauchinango', 'branch-chignahuapan',
          TransferStatus.approved, 2, [_line(3, '28', 'Azul', 2)],
          approver: _luis.$2),
      t(8, _rosa, 'branch-xicotepec', 'branch-chignahuapan',
          TransferStatus.requested, 3, [_line(5, 'U', 'Rosa', 2)]),
    ]);

    AppNotification n(
      int id,
      int transferId,
      NotificationType type,
      String message,
      bool read,
      int hoursAgo,
    ) => AppNotification(
      id: id,
      transferId: transferId,
      type: type,
      message: message,
      read: read,
      createdAt: now.subtract(Duration(hours: hoursAgo)),
    );
    _notifications.addAll([
      n(5, 5, NotificationType.rejected,
          'Tu traspaso #5 fue rechazado.', false, 20),
      n(4, 3, NotificationType.inTransit,
          'Tu traspaso #3 va en camino.', false, 30),
      n(3, 2, NotificationType.approved,
          'Tu traspaso #2 fue aprobado.', false, 40),
      n(2, 4, NotificationType.received,
          'Tu traspaso #4 ya fue recibido.', true, 90),
      n(1, 4, NotificationType.approved,
          'Tu traspaso #4 fue aprobado.', true, 120),
    ]);
  }

  /// Traspasos que el usuario puede ver: el empleado, los que solicitó; el
  /// gerente, los de su sucursal como origen o destino.
  List<Transfer> visibleTo(User user) {
    final visible = _transfers.where((transfer) {
      if (transfer.requesterId == user.id) return true;
      if (user.role == AppRole.manager) {
        final branch = user.branch?.id;
        return branch != null &&
            (transfer.originBranchId == branch ||
                transfer.destinationBranchId == branch);
      }
      return false;
    }).toList()
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
    return visible;
  }

  Transfer byId(User user, int id) {
    final found = visibleTo(user).where((t) => t.id == id);
    if (found.isEmpty) {
      throw const TransferFailure(TransferFailureType.notFound);
    }
    return found.first;
  }

  /// Agrega una solicitud en estado `requested`. Rechaza con
  /// `insufficientStock` si una línea pide más de lo que tiene el origen.
  Transfer add(TransferRequest request, User user) {
    final destination = user.branch;
    if (destination == null || request.lines.isEmpty) {
      throw const TransferFailure(TransferFailureType.invalid);
    }
    if (request.originBranchId == destination.id) {
      throw const TransferFailure(TransferFailureType.invalid);
    }
    final catalog = _catalog;
    if (catalog != null) {
      for (final line in request.lines) {
        final available = catalog
            .stockOf(line.prendaId)
            .where(
              (item) =>
                  item.branchId == request.originBranchId &&
                  item.size == line.size &&
                  item.color == line.color,
            )
            .fold<int>(0, (sum, item) => sum + item.quantity);
        if (line.quantity > available) {
          throw const TransferFailure(TransferFailureType.insufficientStock);
        }
      }
    }
    final now = _clock();
    final transfer = Transfer(
      id: _nextTransferId++,
      originBranchId: request.originBranchId,
      originBranchName: _branchName(request.originBranchId),
      destinationBranchId: destination.id,
      destinationBranchName: destination.name,
      requesterId: user.id,
      requesterName: user.name,
      status: TransferStatus.requested,
      requestedAt: now,
      updatedAt: now,
      lines: [
        for (final line in request.lines)
          _line(line.prendaId, line.size, line.color, line.quantity),
      ],
    );
    _transfers.add(transfer);
    return transfer;
  }

  /// Cambia el estado de un traspaso, como lo haría la web, y genera su aviso.
  /// Solo para pruebas y demostraciones.
  void changeStatus(int id, TransferStatus status) {
    final index = _transfers.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final old = _transfers[index];
    _transfers[index] = Transfer(
      id: old.id,
      originBranchId: old.originBranchId,
      originBranchName: old.originBranchName,
      destinationBranchId: old.destinationBranchId,
      destinationBranchName: old.destinationBranchName,
      requesterId: old.requesterId,
      requesterName: old.requesterName,
      approverName: old.approverName ?? 'Gerente (prueba)',
      status: status,
      requestedAt: old.requestedAt,
      updatedAt: _clock(),
      lines: old.lines,
    );
    final type = switch (status) {
      TransferStatus.requested => NotificationType.requested,
      TransferStatus.approved => NotificationType.approved,
      TransferStatus.rejected => NotificationType.rejected,
      TransferStatus.inTransit => NotificationType.inTransit,
      TransferStatus.received => NotificationType.received,
    };
    arrive(id, type, 'Tu traspaso #$id cambió a ${status.label.toLowerCase()}.');
  }

  /// Hace "llegar" un aviso nuevo sin leer.
  AppNotification arrive(int transferId, NotificationType type, String message) {
    final notification = AppNotification(
      id: _nextNotificationId++,
      transferId: transferId,
      type: type,
      message: message,
      read: false,
      createdAt: _clock(),
    );
    _notifications.insert(0, notification);
    return notification;
  }

  List<AppNotification> get notifications =>
      List.unmodifiable(_notifications);

  int get unread => _notifications.where((n) => !n.read).length;

  AppNotification markRead(int id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index < 0) {
      throw const TransferFailure(TransferFailureType.notFound);
    }
    _notifications[index] = _notifications[index].copyWith(read: true);
    return _notifications[index];
  }

  int markAllRead() {
    var marked = 0;
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].read) {
        _notifications[i] = _notifications[i].copyWith(read: true);
        marked++;
      }
    }
    return marked;
  }
}

/// Traspasos simulados. [currentUser] entrega el usuario de la sesión.
class MockTraspasoRepository implements TraspasoRepository {
  MockTraspasoRepository(this._store, this._currentUser);

  final MockTransferStore _store;
  final User? Function() _currentUser;

  User get _user {
    final user = _currentUser();
    if (user == null) throw const TransferFailure(TransferFailureType.forbidden);
    return user;
  }

  @override
  Future<List<Transfer>> list({TransferStatus? status}) async {
    await Future<void>.delayed(_store.delay);
    final all = _store.visibleTo(_user);
    return status == null ? all : [for (final t in all) if (t.status == status) t];
  }

  @override
  Future<Transfer> getById(int id) async {
    await Future<void>.delayed(_store.delay);
    return _store.byId(_user, id);
  }

  @override
  Future<Transfer> request(TransferRequest request) async {
    await Future<void>.delayed(_store.delay);
    return _store.add(request, _user);
  }
}

/// Avisos simulados.
class MockNotificacionRepository implements NotificacionRepository {
  MockNotificacionRepository(this._store);

  final MockTransferStore _store;

  @override
  Future<int> unreadCount() async {
    await Future<void>.delayed(_store.delay);
    return _store.unread;
  }

  @override
  Future<List<AppNotification>> list() async {
    await Future<void>.delayed(_store.delay);
    return _store.notifications;
  }

  @override
  Future<AppNotification> markRead(int id) async {
    await Future<void>.delayed(_store.delay);
    return _store.markRead(id);
  }

  @override
  Future<int> markAllRead() async {
    await Future<void>.delayed(_store.delay);
    return _store.markAllRead();
  }
}
