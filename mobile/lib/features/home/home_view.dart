import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/brand_logo.dart';
import '../../shared/glass_card.dart';
import '../../shared/notification_badge.dart';
import '../notificaciones/notificaciones_view_model.dart';
import '../notificaciones/push_view_model.dart';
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
  });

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

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_showForbiddenNotice);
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
    await widget.push
        ?.unregister()
        .timeout(const Duration(seconds: 3), onTimeout: () {});
    await widget.viewModel.logout();
    if (mounted) setState(() => _loggingOut = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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

  Widget _buildContent() {
    final vm = widget.viewModel;
    return Column(
      children: [
        Expanded(child: _buildScrollable(vm)),
        // El botón queda fijo al pie para alcanzarlo siempre con una mano.
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: OutlinedButton.icon(
            onPressed: _loggingOut ? null : _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
        ),
      ],
    );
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
                    Icon(Icons.notifications_active_outlined, color: AppColors.pink),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Avisos en tu teléfono',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Te avisamos cuando cambie el estado de tus traspasos, '
                  'aunque no tengas la app abierta.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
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

  Widget _buildScrollable(HomeViewModel vm) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      children: [
        Row(
          children: [
            const GlassCard(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: BrandLogo(height: 44),
            ),
            const SizedBox(width: 12),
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
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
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
        const SizedBox(height: 24),
        const Text(
          'Secciones',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
        ),
        const SizedBox(height: 8),
        for (final section in vm.sections) ...[
          _SectionTile(
            section: section,
            onTap: widget.onOpenSection == null
                ? null
                : () => widget.onOpenSection!(section.id),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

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

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section, this.onTap});

  final HomeSection section;
  final VoidCallback? onTap;

  IconData get _icon {
    switch (section.id) {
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

  @override
  Widget build(BuildContext context) {
    final hint = section.hint;
    return Semantics(
      label: hint == null
          ? section.title
          : '${section.title}, ${hint.toLowerCase()}, no disponible',
      enabled: section.enabled,
      button: section.enabled,
      excludeSemantics: true,
      child: Opacity(
        opacity: section.enabled ? 1 : 0.6,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: section.enabled ? onTap : null,
          child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Row(
            children: [
              Icon(_icon, color: AppColors.violet),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  section.title,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              if (hint == null && section.enabled)
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              if (hint != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.amber),
                  ),
                  child: Text(
                    hint,
                    style: const TextStyle(color: AppColors.amber, fontSize: 12),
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
