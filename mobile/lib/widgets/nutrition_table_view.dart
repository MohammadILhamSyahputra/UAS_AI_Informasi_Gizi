import 'package:flutter/material.dart';

import '../data/models/analysis_result.dart';

class NutritionTableView extends StatelessWidget {
  const NutritionTableView({
    super.key,
    required this.nutrition,
  });

  final NutritionFacts nutrition;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasMeta = nutrition.servingSize != null ||
        nutrition.servingsPerPackage != null ||
        nutrition.energy != null ||
        nutrition.energyFromFat != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.table_chart_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Informasi Nilai Gizi Terbaca',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            if (hasMeta) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (nutrition.servingSize != null)
                    _MetaChip(label: 'Takaran Saji', value: nutrition.servingSize!),
                  if (nutrition.servingsPerPackage != null)
                    _MetaChip(
                      label: 'Sajian/Kemasan',
                      value: nutrition.servingsPerPackage!,
                    ),
                  if (nutrition.energy != null)
                    _MetaChip(label: 'Energi Total', value: nutrition.energy!),
                  if (nutrition.energyFromFat != null)
                    _MetaChip(
                      label: 'Energi Lemak',
                      value: nutrition.energyFromFat!,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (nutrition.nutrients.isEmpty)
              Text(
                'Tidak ada rincian zat gizi tambahan yang terdeteksi.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              )
            else ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        'Zat Gizi',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'Jumlah',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '%AKG',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              for (var i = 0; i < nutrition.nutrients.length; i++) ...[
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          nutrition.nutrients[i].name,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          nutrition.nutrients[i].amount,
                          textAlign: TextAlign.right,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          nutrition.nutrients[i].percentAkg ?? '-',
                          textAlign: TextAlign.right,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < nutrition.nutrients.length - 1)
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
