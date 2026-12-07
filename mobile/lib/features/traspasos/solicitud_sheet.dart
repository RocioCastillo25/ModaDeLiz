import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/stock_item.dart';
import '../../data/models/transfer.dart';
import '../../shared/error_message.dart';
import '../../shared/primary_button.dart';
import '../../shared/traspaso_status_badge.dart';
import 'solicitud_view_model.dart';

/// Hoja inferior para solicitar piezas de una prenda a otra sucursal.
class SolicitudSheet extends StatefulWidget {
  const SolicitudSheet({
    super.key,
    required this.viewModel,
    required this.onOpenDetail,
  });

  final SolicitudViewModel viewModel;

  /// Abre el detalle del traspaso recién solicitado.
  final void Function(Transfer transfer) onOpenDetail;

  @override
  State<SolicitudSheet> createState() => _SolicitudSheetState();
}

class _SolicitudSheetState extends State<SolicitudSheet> {
  SolicitudViewModel get _vm => widget.viewModel;

  Future<void> _changeOrigin(String? branchId) async {
    if (branchId == null || branchId == _vm.origin) return;
    if (_vm.selectOrigin(branchId)) return;
    // Hay líneas armadas: se pide confirmar porque la lista se vacía.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cambiar de sucursal?'),
        content: const Text(
          'Cada sucursal tiene sus propias existencias, así que la lista de '
          'tallas y colores se vaciará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cambiar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _vm.confirmOriginChange();
    } else {
      _vm.cancelOriginChange();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + bottom),
      child: SingleChildScrollView(
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Solicitar traspaso',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                _vm.prendaName,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ..._content(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content() {
    switch (_vm.status) {
      case SolicitudStatus.editing:
        return _editing();
      case SolicitudStatus.confirming:
      case SolicitudStatus.submitting:
      case SolicitudStatus.error:
        return _confirming();
      case SolicitudStatus.insufficient:
        return _insufficient();
      case SolicitudStatus.done:
        return _done();
    }
  }

  List<Widget> _editing() {
    final combos = _vm.availableCombos;
    return [
      DropdownButtonFormField<String>(
        key: ValueKey('origen-${_vm.origin}'),
        initialValue: _vm.origin,
        isExpanded: true,
        decoration: const InputDecoration(labelText: '¿A qué sucursal se lo pides?'),
        items: [
          for (final branch in _vm.origins)
            DropdownMenuItem(value: branch.id, child: Text(branch.name)),
        ],
        onChanged: _changeOrigin,
      ),
      const SizedBox(height: 4),
      Text(
        'Llegará a ${_vm.destinationName}.',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      const SizedBox(height: 16),
      if (_vm.origin == null)
        const Text(
          'Elige una sucursal para ver sus tallas y colores.',
          style: TextStyle(color: AppColors.textSecondary),
        )
      else ...[
        const Text(
          'Piezas que necesitas',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _vm.lines.length; i++) _lineTile(i),
        if (_vm.notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_vm.notice!, style: const TextStyle(color: AppColors.amber)),
          ),
        if (combos.isNotEmpty && _vm.canAddMore)
          PopupMenuButton<StockItem>(
            tooltip: 'Agregar talla y color',
            onSelected: _vm.addLine,
            itemBuilder: (context) => [
              for (final item in combos)
                PopupMenuItem(
                  value: item,
                  child: Text(
                    'Talla ${item.size} · ${item.color}  (${item.quantity} '
                    '${item.quantity == 1 ? 'pieza' : 'piezas'})',
                  ),
                ),
            ],
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.pink, width: 1.5),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, color: AppColors.pink),
                  SizedBox(width: 6),
                  Text(
                    'Agregar talla y color',
                    style: TextStyle(color: AppColors.pinkText, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
      ],
      const SizedBox(height: 16),
      PrimaryButton(
        label: 'Continuar',
        onPressed: _vm.canContinue ? _vm.confirm : null,
      ),
    ];
  }

  Widget _lineTile(int index) {
    final line = _vm.lines[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  'Talla ${line.size} · ${line.color}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: TextFormField(
                key: ValueKey('cantidad-${line.stockId}'),
                initialValue: line.text,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (text) => _vm.setQuantity(index, text),
                decoration: InputDecoration(
                  labelText: 'Cantidad',
                  errorText: _vm.lineError(index),
                  helperText: _vm.lineWarning(index),
                  helperMaxLines: 2,
                  helperStyle: const TextStyle(color: AppColors.amber),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Quitar talla ${line.size} ${line.color}',
              onPressed: () => _vm.removeLine(index),
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _confirming() {
    final busy = _vm.status == SolicitudStatus.submitting;
    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.pinkSoft.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.pink),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '¿Confirmas la solicitud?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(_vm.prendaName, style: const TextStyle(fontSize: 16)),
            for (final line in _vm.summaryLines)
              Text(line, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('De: ${_vm.originName}'),
            Text('Para: ${_vm.destinationName}'),
          ],
        ),
      ),
      if (_vm.status == SolicitudStatus.error && _vm.errorMessage != null) ...[
        const SizedBox(height: 12),
        ErrorMessage(message: _vm.errorMessage!),
      ],
      const SizedBox(height: 16),
      PrimaryButton(
        label: _vm.status == SolicitudStatus.error ? 'Reintentar' : 'Confirmar solicitud',
        isLoading: busy,
        onPressed: _vm.canSubmit ? _vm.submit : null,
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: busy ? null : _vm.backToEditing,
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AppColors.pinkText,
        ),
        child: const Text('Volver'),
      ),
    ];
  }

  List<Widget> _insufficient() {
    return [
      ErrorMessage(
        message: _vm.errorMessage ?? 'No hay suficientes piezas en esa sucursal.',
        icon: Icons.warning_amber_rounded,
        color: AppColors.amber,
      ),
      const SizedBox(height: 4),
      const Text(
        'No se creó ninguna solicitud. Corrige las cantidades e inténtalo de nuevo.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
      const SizedBox(height: 16),
      PrimaryButton(label: 'Corregir cantidades', onPressed: _vm.backToEditing),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AppColors.pinkText,
        ),
        child: const Text('Cerrar'),
      ),
    ];
  }

  List<Widget> _done() {
    final result = _vm.result;
    return [
      const Row(
        children: [
          Icon(Icons.check_circle, color: AppColors.cyan, size: 28),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Solicitud enviada',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (result != null) ...[
        Text('Traspaso #${result.id} de ${result.originBranchName} a '
            '${result.destinationBranchName}.'),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TraspasoStatusBadge(status: result.status),
        ),
      ],
      const SizedBox(height: 16),
      if (result != null)
        PrimaryButton(
          label: 'Ver detalle',
          onPressed: () {
            Navigator.of(context).pop();
            widget.onOpenDetail(result);
          },
        ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AppColors.pinkText,
        ),
        child: const Text('Listo'),
      ),
    ];
  }
}
