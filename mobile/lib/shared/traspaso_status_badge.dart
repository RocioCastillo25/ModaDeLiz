import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../data/models/transfer.dart';

/// Estado de un traspaso con texto e ícono propios, además del color.
class TraspasoStatusBadge extends StatelessWidget {
  const TraspasoStatusBadge({super.key, required this.status, this.compact = false});

  final TransferStatus status;

  /// Versión pequeña para las filas de la lista.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (status) {
      TransferStatus.requested => (Icons.hourglass_top_rounded, AppColors.amber),
      TransferStatus.approved => (Icons.thumb_up_alt_outlined, AppColors.cyan),
      TransferStatus.rejected => (Icons.block, AppColors.danger),
      TransferStatus.inTransit => (Icons.local_shipping_outlined, AppColors.violet),
      TransferStatus.received => (Icons.check_circle_outline, AppColors.cyan),
    };
    return Semantics(
      label: 'Estado: ${status.label}',
      child: ExcludeSemantics(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: compact ? 3 : 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.7)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: compact ? 14 : 18, color: color),
              SizedBox(width: compact ? 4 : 6),
              Flexible(
                child: Text(
                  status.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 12 : 14,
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
