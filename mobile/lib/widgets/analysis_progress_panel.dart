import 'package:flutter/material.dart';

import '../logic/analysis_controller.dart';

class AnalysisProgressPanel extends StatelessWidget {
  const AnalysisProgressPanel({
    super.key,
    required this.stages,
  });

  final List<PipelineStageItem> stages;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Sedang Menganalisa Produk...',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < stages.length; i++) ...[
              _StageRow(stage: stages[i]),
              if (i < stages.length - 1) const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage});

  final PipelineStageItem stage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final Widget leading = switch (stage.status) {
      PipelineStageStatus.pending => Icon(
          Icons.radio_button_unchecked,
          size: 20,
          color: scheme.outline,
        ),
      PipelineStageStatus.running => SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: scheme.primary,
          ),
        ),
      PipelineStageStatus.done => const Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: Color(0xFF059669),
        ),
      PipelineStageStatus.failed => const Icon(
          Icons.error_rounded,
          size: 20,
          color: Color(0xFFDC2626),
        ),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: leading,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      stage.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: stage.status == PipelineStageStatus.running
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: stage.status == PipelineStageStatus.pending
                                ? scheme.onSurfaceVariant
                                : scheme.onSurface,
                          ),
                    ),
                  ),
                  if (stage.elapsedMs != null)
                    Text(
                      '${stage.elapsedMs!.round()} ms',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                ],
              ),
              if (stage.detail != null) ...[
                const SizedBox(height: 2),
                Text(
                  stage.detail!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: stage.status == PipelineStageStatus.failed
                            ? const Color(0xFFB91C1C)
                            : scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
