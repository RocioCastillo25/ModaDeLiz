import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/transfer.dart';
import '../../shared/date_format.dart';
import '../../shared/error_message.dart';
import '../../shared/gradient_background.dart';
import '../../shared/traspaso_status_badge.dart';
import 'mis_solicitudes_view_model.dart';

/// Lista de traspasos con filtro por estado: "Mis solicitudes" o, para un
/// gerente, "Traspasos de mi sucursal" (solo lectura).
class MisSolicitudesView extends StatefulWidget {
  const MisSolicitudesView({
    super.key,
    required this.viewModel,
    required this.title,
    required this.onOpenDetail,
  });

  final MisSolicitudesViewModel viewModel;
  final String title;

  /// Abre el detalle de un traspaso.
  final void Function(Transfer transfer) onOpenDetail;

  @override
  State<MisSolicitudesView> createState() => _MisSolicitudesViewState();
}

class _MisSolicitudesViewState extends State<MisSolicitudesView> {
  MisSolicitudesViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_showRefreshError);
    _vm.load();
  }

  @override
  void dispose() {
    _vm.removeListener(_showRefreshError);
    super.dispose();
  }

  void _showRefreshError() {
    final message = _vm.refreshError;
    if (!mounted || message == null) return;
    _vm.clearRefreshError();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
                    _filters(),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              widget.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _chip('Todas', null),
          for (final status in TransferStatus.values) _chip(status.label, status),
        ],
      ),
    );
  }

  Widget _chip(String label, TransferStatus? status) {
    final selected = _vm.statusFilter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: true,
        onSelected: (_) => _vm.setStatus(status),
        selectedColor: AppColors.pinkSoft,
        labelStyle: TextStyle(
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _body() {
    switch (_vm.status) {
      case MisSolicitudesStatus.loading:
        return const Center(child: CircularProgressIndicator(color: AppColors.pink));
      case MisSolicitudesStatus.error:
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            ErrorMessage(
              message: _vm.errorMessage ?? 'No pudimos cargar los traspasos.',
              onRetry: _vm.retry,
            ),
          ],
        );
      case MisSolicitudesStatus.empty:
        return RefreshIndicator(
          color: AppColors.pink,
          onRefresh: _vm.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [_emptyState()],
          ),
        );
      case MisSolicitudesStatus.data:
        return RefreshIndicator(
          color: AppColors.pink,
          onRefresh: _vm.refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: _vm.items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final transfer = _vm.items[index];
              return _TransferTile(
                transfer: transfer,
                branchMode: _vm.mode == TransferListMode.branch,
                isMine: transfer.isRequestedBy(_vm.userId),
                onTap: () => widget.onOpenDetail(transfer),
              );
            },
          ),
        );
    }
  }

  Widget _emptyState() {
    final filtered = _vm.statusFilter != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 80, 32, 32),
      child: Column(
        children: [
          const Icon(Icons.swap_horiz, size: 56, color: AppColors.pink),
          const SizedBox(height: 12),
          Text(
            filtered
                ? 'No hay traspasos en estado ${_vm.statusFilter!.label.toLowerCase()}.'
                : (_vm.mode == TransferListMode.mine
                      ? 'Aún no has solicitado ningún traspaso.'
                      : 'Tu sucursal no tiene traspasos.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            filtered
                ? 'Quita el filtro para ver los demás.'
                : 'Pide piezas desde la ficha de una prenda.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _TransferTile extends StatelessWidget {
  const _TransferTile({
    required this.transfer,
    required this.branchMode,
    required this.isMine,
    required this.onTap,
  });

  final Transfer transfer;
  final bool branchMode;
  final bool isMine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pieces = transfer.totalPieces;
    final route = '${transfer.originBranchName} → ${transfer.destinationBranchName}';
    return Semantics(
      button: true,
      label: '${transfer.summary}, $pieces piezas, ${transfer.status.label}, '
          '$route, ${formatDate(transfer.requestedAt)}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.glass,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.glassBorder, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        transfer.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TraspasoStatusBadge(status: transfer.status, compact: true),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$pieces ${pieces == 1 ? 'pieza' : 'piezas'} · $route',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  branchMode
                      ? '${isMine ? 'Solicitado por ti' : 'Solicitó ${transfer.requesterName}'} · '
                            '${formatDate(transfer.requestedAt)}'
                      : 'Solicitado el ${formatDate(transfer.requestedAt)}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
