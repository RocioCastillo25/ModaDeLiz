import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/transfer.dart';
import '../../shared/glass_card.dart';
import '../../shared/notification_badge.dart';
import '../notificaciones/notificaciones_view_model.dart';
import '../notificaciones/push_view_model.dart';
import '../traspasos/mis_solicitudes_view_model.dart';
import '../../shared/gradient_background.dart';
import 'home_view_model.dart';

/// Pantalla principal: confirma quién entró y muestra los accesos futuros.
class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    required this.viewModel,
    this.onOpenSection,
    this.notifications,
    this.onOpenNotifications,
    this.push,
    this.onChangePassword,
    this.recentTransfers,
    this.onOpenTransfer,
    this.onOpenTransfers,
  });

  /// Últimos traspasos propios. Si es `null`, la tarjeta no se muestra.
  final MisSolicitudesViewModel? recentTransfers;

  /// Abre el detalle de un traspaso.
  final void Function(Transfer transfer)? onOpenTransfer;

  /// Abre la lista completa de traspasos propios.
  final VoidCallback? onOpenTransfers;

  /// Abre el cambio de contraseña. Si es `null`, la opción no se muestra.
  final VoidCallback? onChangePassword;

  /// Push del teléfono: muestra la explicación la primera vez.
  final PushViewModel? push;

  final HomeViewModel viewModel;

  /// Avisos: aporta el número de no leídos del indicador.
  final NotificacionesViewModel? notifications;

  /// Se llama al tocar el botón de notificaciones.
  final VoidCallback? onOpenNotifications;

  /// Se llama al tocar una sección disponible (búsqueda, escáner...).
  final void Function(HomeSectionId id)? onOpenSection;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _loggingOut = false;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_showForbiddenNotice);
    // Datos de las tarjetas de actividad reciente.
    widget.recentTransfers?.load();
    widget.notifications?.loadList();
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_showForbiddenNotice);
    super.dispose();
  }

  /// Un 403 avisa de la falta de permisos sin cerrar la sesión.
  void _showForbiddenNotice() {
    if (!mounted || !widget.viewModel.takeForbiddenNotice()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No tienes permiso para realizar esta acción.'),
      ),
    );
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    // La baja del teléfono necesita la sesión: va antes de cerrarla.
    await widget.push?.unregister().timeout(
      const Duration(seconds: 3),
      onTimeout: () {},
    );
    await widget.viewModel.logout();
    if (mounted) setState(() => _loggingOut = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(),
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListenableBuilder(
                listenable: widget.viewModel,
                builder: (context, _) => _buildContent(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Menú lateral: accesos a las secciones, cambio de contraseña y cierre de sesión.
  Widget _buildDrawer() {
    final vm = widget.viewModel;
    void close() => Navigator.of(context).pop();
    return Drawer(
      backgroundColor: AppColors.backgroundEnd,
      child: SafeArea(
        // Todo en una lista desplazable: con letra grande nada se corta.
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CheckLizz',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.pinkText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vm.userName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${vm.roleLabel} · ${vm.branchName}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.pinkSoft),
            for (final section in vm.sections)
              ListTile(
                minTileHeight: 56,
                enabled: section.enabled,
                leading: Icon(
                  _sectionIcon(section.id),
                  color: AppColors.violet,
                ),
                title: Text(section.title),
                subtitle: section.hint == null ? null : Text(section.hint!),
                onTap: () {
                  close();
                  widget.onOpenSection?.call(section.id);
                },
              ),
            const Divider(color: AppColors.pinkSoft),
            if (widget.onChangePassword != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(
                  Icons.lock_reset,
                  color: AppColors.pinkText,
                ),
                title: const Text('Cambiar contraseña'),
                onTap: () {
                  close();
                  widget.onChangePassword!();
                },
              ),
            ListTile(
              minTileHeight: 56,
              enabled: !_loggingOut,
              leading: const Icon(Icons.logout, color: AppColors.pinkText),
              title: const Text('Cerrar sesión'),
              onTap: () {
                close();
                _logout();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final vm = widget.viewModel;
    return Column(children: [Expanded(child: _buildScrollable(vm))]);
  }

  /// Explicación previa al permiso de notificaciones del teléfono. Solo
  /// aparece la primera vez; el permiso del sistema se pide hasta aceptar.
  Widget _pushExplanation() {
    return ListenableBuilder(
      listenable: widget.push!,
      builder: (context, _) {
        if (widget.push!.status != PushStatus.needsExplanation) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      color: AppColors.pink,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Avisos en tu teléfono',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Te avisamos cuando cambie el estado de tus traspasos, '
                  'aunque no tengas la app abierta.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: widget.push!.accept,
                        child: const Text('Activar avisos'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: widget.push!.decline,
                      child: const Text('Ahora no'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Campana de avisos con el número de no leídos.
  Widget _bell() {
    return ListenableBuilder(
      listenable: widget.notifications!,
      builder: (context, _) {
        final count = widget.notifications!.badgeCount;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notificaciones',
              iconSize: 30,
              constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
              color: AppColors.pink,
              onPressed: widget.onOpenNotifications,
              icon: const Icon(Icons.notifications_outlined),
            ),
            if (count > 0)
              Positioned(
                right: 0,
                top: 0,
                child: IgnorePointer(child: NotificationBadge(count: count)),
              ),
          ],
        );
      },
    );
  }

  /// Tarjeta con los 3 traspasos propios más recientes.
  Widget _recentTransfersCard() {
    final recent = widget.recentTransfers!;
    return ListenableBuilder(
      listenable: recent,
      builder: (context, _) {
        final Widget content;
        switch (recent.status) {
          case MisSolicitudesStatus.loading:
            content = const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.pink),
              ),
            );
          case MisSolicitudesStatus.error:
            content = _RecentMessage(
              recent.errorMessage ?? 'No pudimos cargar tus solicitudes.',
              onRetry: recent.load,
            );
          case MisSolicitudesStatus.empty:
            content = const _RecentMessage(
              'Aún no has pedido traspasos. Cuando pidas uno, lo verás aquí.',
            );
          case MisSolicitudesStatus.data:
            content = Column(
              children: [
                for (final transfer in recent.items.take(3))
                  _RecentRow(
                    icon: Icons.swap_horiz,
                    title: transfer.summary,
                    subtitle:
                        '${transfer.status.label} · ${transfer.totalPieces} ${transfer.totalPieces == 1 ? 'pieza' : 'piezas'}',
                    onTap: widget.onOpenTransfer == null
                        ? null
                        : () => widget.onOpenTransfer!(transfer),
                  ),
              ],
            );
        }
        return _RecentCard(
          title: 'Mis últimas solicitudes',
          seeAllLabel: 'Ver todas',
          onSeeAll: widget.onOpenTransfers,
          child: content,
        );
      },
    );
  }

  /// Tarjeta con los avisos sin leer más recientes.
  Widget _recentNoticesCard() {
    final notices = widget.notifications!;
    return ListenableBuilder(
      listenable: notices,
      builder: (context, _) {
        final unread = [
          for (final item in notices.items)
            if (!item.read) item,
        ].take(3).toList();
        final Widget content;
        if (notices.status == NotificacionesStatus.loading && unread.isEmpty) {
          content = const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.pink),
            ),
          );
        } else if (notices.status == NotificacionesStatus.error &&
            unread.isEmpty) {
          content = _RecentMessage(
            notices.errorMessage ?? 'No pudimos cargar tus avisos.',
            onRetry: notices.loadList,
          );
        } else if (unread.isEmpty) {
          content = const _RecentMessage('No tienes avisos nuevos.');
        } else {
          content = Column(
            children: [
              for (final item in unread)
                _RecentRow(
                  icon: _noticeIcon(item.type),
                  title: item.message,
                  subtitle: '',
                  onTap: widget.onOpenNotifications,
                ),
            ],
          );
        }
        return _RecentCard(
          title: 'Avisos recientes',
          seeAllLabel: 'Ver todos',
          onSeeAll: widget.onOpenNotifications,
          child: content,
        );
      },
    );
  }

  IconData _noticeIcon(NotificationType type) {
    switch (type) {
      case NotificationType.approved:
        return Icons.check_circle_outline;
      case NotificationType.rejected:
        return Icons.cancel_outlined;
      case NotificationType.inTransit:
        return Icons.local_shipping_outlined;
      case NotificationType.received:
        return Icons.inventory_2_outlined;
      case NotificationType.requested:
      case NotificationType.unknown:
        return Icons.notifications_outlined;
    }
  }

  Widget _buildScrollable(HomeViewModel vm) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Abrir menú',
              iconSize: 28,
              constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
              color: AppColors.pinkText,
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              icon: const Icon(Icons.menu),
            ),
            // Se reduce solo si no cabe, para no cortarse en pantallas pequeñas.
            const Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'CheckLizz',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pink,
                  ),
                ),
              ),
            ),
            if (widget.notifications != null) _bell(),
          ],
        ),
        if (widget.push != null) _pushExplanation(),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hola,',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
              ),
              Text(
                vm.userName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _InfoRow(
                icon: Icons.badge_outlined,
                label: 'Rol',
                value: vm.roleLabel,
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.storefront_outlined,
                label: 'Sucursal',
                value: vm.branchName,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (vm.sections.any((x) => x.id == HomeSectionId.search && x.enabled))
          _SearchBar(
            onTap: () => widget.onOpenSection?.call(HomeSectionId.search),
          ),
        if (widget.recentTransfers != null) ...[
          const SizedBox(height: 20),
          _recentTransfersCard(),
        ],
        if (widget.notifications != null) ...[
          const SizedBox(height: 20),
          _recentNoticesCard(),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(icon, color: AppColors.pink),
          const SizedBox(width: 12),
          // Etiqueta y valor van en un solo texto para que, con la letra muy
          // ampliada, se parta por palabras en lugar de desbordarse.
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  TextSpan(
                    text: value,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _sectionIcon(HomeSectionId id) {
  switch (id) {
    case HomeSectionId.search:
      return Icons.search;
    case HomeSectionId.scanner:
      return Icons.qr_code_scanner;
    case HomeSectionId.transfers:
      return Icons.swap_horiz;
    case HomeSectionId.branchTransfers:
      return Icons.store_mall_directory_outlined;
    case HomeSectionId.help:
      return Icons.help_outline;
  }
}

/// Tarjeta de actividad reciente: título, enlace «Ver todo» y contenido.
class _RecentCard extends StatelessWidget {
  const _RecentCard({
    required this.title,
    required this.seeAllLabel,
    required this.onSeeAll,
    required this.child,
  });

  final String title;
  final String seeAllLabel;
  final VoidCallback? onSeeAll;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (onSeeAll != null)
                TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: AppColors.pinkText,
                  ),
                  child: Text(seeAllLabel),
                ),
            ],
          ),
          child,
        ],
      ),
    );
  }
}

/// Fila tocable de una tarjeta de actividad (mínimo 56 px de alto).
class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
          child: Row(
            children: [
              Icon(icon, color: AppColors.violet),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: subtitle.isEmpty ? 3 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentMessage extends StatelessWidget {
  const _RecentMessage(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, right: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

/// Buscador en píldora: al tocarlo abre la búsqueda de prendas.
class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Abrir la búsqueda de prendas',
      button: true,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(32),
        onTap: onTap,
        child: const GlassCard(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Icon(Icons.search, color: AppColors.pinkText),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Nombre, talla, color o código',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
