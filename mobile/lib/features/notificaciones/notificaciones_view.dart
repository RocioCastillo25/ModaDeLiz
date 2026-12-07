import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/app_notification.dart';
import '../../shared/date_format.dart';
import '../../shared/error_message.dart';
import '../../shared/gradient_background.dart';
import 'notificaciones_view_model.dart';

/// Centro de avisos: lista de avisos con los no leídos distinguidos con texto
/// e ícono. Tocar uno abre el traspaso relacionado.
class NotificacionesView extends StatefulWidget {
  const NotificacionesView({
    super.key,
    required this.viewModel,
    required this.onOpenTransfer,
  });

  final NotificacionesViewModel viewModel;

  /// Abre el detalle de un traspaso.
  final void Function(int transferId) onOpenTransfer;

  @override
  State<NotificacionesView> createState() => _NotificacionesViewState();
}

class _NotificacionesViewState extends State<NotificacionesView> {
  NotificacionesViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    // Se difiere al primer cuadro: cargar notifica y no debe ocurrir al construir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _vm.loadList();
      _vm.refreshSummary();
    });
  }

  Future<void> _open(AppNotification notification) async {
    final transferId = await _vm.open(notification);
    if (transferId != null && mounted) widget.onOpenTransfer(transferId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListenableBuilder(
                listenable: _vm,
                builder: (context, _) => Column(
                  children: [
                    _header(),
                    Expanded(child: _body()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final hasUnread = _vm.items.any((n) => !n.read);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Volver',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back),
              ),
              const Expanded(
                child: Text(
                  'Notificaciones',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: hasUnread ? _vm.markAllRead : null,
              style: TextButton.styleFrom(foregroundColor: AppColors.pinkText),
              child: const Text('Marcar todo como leído'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    switch (_vm.status) {
      case NotificacionesStatus.idle:
      case NotificacionesStatus.loading:
        return const Center(child: CircularProgressIndicator(color: AppColors.pink));
      case NotificacionesStatus.error:
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            ErrorMessage(
              message: _vm.errorMessage ?? 'No pudimos cargar tus avisos.',
              onRetry: _vm.loadList,
            ),
          ],
        );
      case NotificacionesStatus.empty:
        return RefreshIndicator(
          color: AppColors.pink,
          onRefresh: _vm.loadList,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              Padding(
                padding: EdgeInsets.fromLTRB(32, 80, 32, 32),
                child: Column(
                  children: [
                    Icon(Icons.notifications_none, size: 56, color: AppColors.pink),
                    SizedBox(height: 12),
                    Text(
                      'No tienes avisos.',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Aquí verás cuando cambie el estado de tus traspasos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      case NotificacionesStatus.data:
        return RefreshIndicator(
          color: AppColors.pink,
          onRefresh: () async {
            await _vm.loadList();
            await _vm.refreshSummary();
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: _vm.items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notification = _vm.items[index];
              return _NotificationTile(
                notification: notification,
                onTap: () => _open(notification),
              );
            },
          ),
        );
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  IconData get _icon => switch (notification.type) {
    NotificationType.requested => Icons.hourglass_top_rounded,
    NotificationType.approved => Icons.thumb_up_alt_outlined,
    NotificationType.rejected => Icons.block,
    NotificationType.inTransit => Icons.local_shipping_outlined,
    NotificationType.received => Icons.check_circle_outline,
    NotificationType.unknown => Icons.notifications_none,
  };

  @override
  Widget build(BuildContext context) {
    final unread = !notification.read;
    return Semantics(
      button: true,
      label: '${unread ? 'Sin leer. ' : ''}${notification.message}, '
          '${formatDateTime(notification.createdAt)}',
      excludeSemantics: true,
      child: Material(
        color: unread ? AppColors.pinkSoft.withValues(alpha: 0.3) : AppColors.glass,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: unread ? AppColors.pink : AppColors.glassBorder,
            width: unread ? 2 : 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_icon, color: AppColors.pink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.message,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: unread ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatDateTime(notification.createdAt),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unread)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.pink,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Nuevo',
                      style: TextStyle(
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
