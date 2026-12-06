import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/glass_card.dart';
import '../../shared/gradient_background.dart';
import 'ayuda_view_model.dart';

/// Ayuda breve: cómo buscar, escanear, descontar y solicitar un traspaso, y la
/// versión instalada.
class AyudaView extends StatelessWidget {
  const AyudaView({super.key, required this.viewModel});

  final AyudaViewModel viewModel;

  IconData _icon(AyudaTopicId id) => switch (id) {
    AyudaTopicId.search => Icons.search,
    AyudaTopicId.scan => Icons.qr_code_scanner,
    AyudaTopicId.sale => Icons.remove_circle_outline,
    AyudaTopicId.transfer => Icons.swap_horiz,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) => Column(
                  children: [
                    _header(context),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        children: [
                          for (var i = 0; i < viewModel.topics.length; i++) ...[
                            _topic(i),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              viewModel.versionLabel,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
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
              'Ayuda',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topic(int index) {
    final topic = viewModel.topics[index];
    final expanded = viewModel.expandedIndex == index;
    return Semantics(
      button: true,
      expanded: expanded,
      label: topic.title,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => viewModel.toggle(index),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_icon(topic.id), color: AppColors.violet),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      topic.title,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more),
                ],
              ),
              if (expanded) ...[
                const SizedBox(height: 12),
                for (var s = 0; s < topic.steps.length; s++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.pink,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${s + 1}',
                            style: const TextStyle(
                              color: AppColors.onPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            topic.steps[s],
                            style: const TextStyle(fontSize: 16, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
