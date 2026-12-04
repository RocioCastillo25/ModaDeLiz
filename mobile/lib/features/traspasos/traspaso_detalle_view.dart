import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/transfer.dart';
import '../../shared/date_format.dart';
import '../../shared/error_message.dart';
import '../../shared/glass_card.dart';
import '../../shared/gradient_background.dart';
import '../../shared/traspaso_status_badge.dart';
import 'traspaso_detalle_view_model.dart';

/// Detalle de un traspaso. Solo lectura: no hay acciones sobre el estado.
class TraspasoDetalleView extends StatefulWidget {
  const TraspasoDetalleView({
    super.key,
    required this.viewModel,
    this.showWebHint = false,
  });

  final TraspasoDetalleViewModel viewModel;

  /// Muestra la leyenda de que las acciones sobre el traspaso se hacen en la
  /// web (para el gerente).
  final bool showWebHint;

  @override
  State<TraspasoDetalleView> createState() => _TraspasoDetalleViewState();
}

class _TraspasoDetalleViewState extends State<TraspasoDetalleView> {
  TraspasoDetalleViewModel get _vm => widget.viewModel;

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
          const Expanded(
            child: Text(
              'Detalle del traspaso',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    switch (_vm.status) {
      case DetalleStatus.loading:
        return const Center(child: CircularProgressIndicator(color: AppColors.pink));
      case DetalleStatus.error:
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            ErrorMessage(
              message: _vm.errorMessage ?? 'No pudimos abrir el traspaso.',
              onRetry: _vm.refresh,
            ),
          ],
        );
      case DetalleStatus.data:
        return _data(_vm.transfer!);
    }
  }

  Widget _data(Transfer transfer) {
    return RefreshIndicator(
      color: AppColors.pink,
      onRefresh: _vm.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Traspaso #${transfer.id}',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                    TraspasoStatusBadge(status: transfer.status),
                  ],
                ),
                const SizedBox(height: 12),
                _row('De', transfer.originBranchName),
                _row('Para', transfer.destinationBranchName),
                _row('Solicitó', transfer.requesterName),
                if (transfer.approverName != null)
                  _row(
                    transfer.status == TransferStatus.rejected
                        ? 'Rechazó'
                        : 'Aprobó',
                    transfer.approverName!,
                  ),
                _row('Solicitado', formatDateTime(transfer.requestedAt)),
                _row('Actualizado', formatDateTime(transfer.updatedAt)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Piezas',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final line in transfer.lines) _lineTile(line),
          const SizedBox(height: 4),
          Text(
            'Total: ${transfer.totalPieces} '
            '${transfer.totalPieces == 1 ? 'pieza' : 'piezas'}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (widget.showWebHint) ...[
            const SizedBox(height: 16),
            const ErrorMessage(
              message:
                  'Las acciones sobre el traspaso (aprobar, rechazar, marcar en '
                  'camino o recibido) se hacen en la página web.',
              icon: Icons.info_outline,
              color: AppColors.cyan,
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _lineTile(TransferLine line) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.description,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Talla ${line.size} · ${line.color}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Text(
              '${line.quantity} ${line.quantity == 1 ? 'pieza' : 'piezas'}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
