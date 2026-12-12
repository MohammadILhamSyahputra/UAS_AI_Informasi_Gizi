import 'package:flutter/material.dart';

import '../data/models/analysis_result.dart';
import '../widgets/nutrition_table_view.dart';
import '../widgets/pipeline_detail_section.dart';
import '../widgets/verdict_banner.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.result,
  });

  final FullAnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final assessment = result.assessment;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Analisa Gizi'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            VerdictBanner(assessment: assessment),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.tips_and_updates_outlined,
                          size: 20,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Saran Konsumsi',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      assessment.recommendation,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            if (assessment.positiveHighlights.isNotEmpty) ...[
              const SizedBox(height: 14),
              _BulletCard(
                title: 'Sorotan Positif',
                items: assessment.positiveHighlights,
                icon: Icons.check_circle_outline_rounded,
                accentColor: const Color(0xFF047857),
              ),
            ],
            if (assessment.cautions.isNotEmpty) ...[
              const SizedBox(height: 14),
              _BulletCard(
                title: 'Perlu Diperhatikan',
                items: assessment.cautions,
                icon: Icons.info_outline_rounded,
                accentColor: const Color(0xFFB45309),
              ),
            ],
            const SizedBox(height: 14),
            NutritionTableView(nutrition: assessment.nutrition),
            const SizedBox(height: 14),
            PipelineDetailSection(result: result),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('Scan Produk Lainnya'),
            ),
            const SizedBox(height: 14),
            Text(
              'Catatan: Analisa ini bersifat informatif berdasarkan teks label gizi dan bukan pengganti saran medis atau ahli gizi profesional.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({
    required this.title,
    required this.items,
    required this.icon,
    required this.accentColor,
  });

  final String title;
  final List<String> items;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              height: 1.4,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
