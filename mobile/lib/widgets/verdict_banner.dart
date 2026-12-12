import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../data/models/analysis_result.dart';

class VerdictBanner extends StatelessWidget {
  const VerdictBanner({
    super.key,
    required this.assessment,
  });

  final GeminiAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.verdictPalette(assessment.verdict);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(palette.icon, size: 30, color: palette.foreground),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assessment.verdictLabel,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: palette.foreground,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (assessment.nutrition.productName != null &&
                        assessment.nutrition.productName!.trim().isNotEmpty)
                      Text(
                        assessment.nutrition.productName!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: palette.foreground.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: [
                    Text(
                      '${assessment.score}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: palette.foreground,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      '/100',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.foreground.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            assessment.summary,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.foreground.withValues(alpha: 0.95),
                  height: 1.45,
                ),
          ),
        ],
      ),
    );
  }
}
