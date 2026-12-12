import 'package:flutter/material.dart';

import '../logic/analysis_controller.dart';

class AnalysisErrorCard extends StatelessWidget {
  const AnalysisErrorCard({
    super.key,
    required this.failure,
    required this.onRetry,
    this.onUseFullImage,
    this.onOpenSettings,
  });

  final AnalysisFailure failure;
  final VoidCallback onRetry;
  final VoidCallback? onUseFullImage;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final isGatewayIssue = failure.code == 'gemini_not_configured' ||
        failure.code == 'unreachable' ||
        failure.code == 'network_error' ||
        failure.code == 'timeout';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Color(0xFF991B1B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  failure.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: const Color(0xFF991B1B),
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            failure.message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF7F1D1D),
                  height: 1.4,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (failure.allowFullImageFallback && onUseFullImage != null)
                FilledButton.tonalIcon(
                  onPressed: onUseFullImage,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  icon: const Icon(Icons.crop_free_rounded, size: 18),
                  label: const Text('Analisa Gambar Penuh'),
                ),
              if (isGatewayIssue && onOpenSettings != null)
                OutlinedButton.icon(
                  onPressed: onOpenSettings,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('Atur Server'),
                ),
              OutlinedButton.icon(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
