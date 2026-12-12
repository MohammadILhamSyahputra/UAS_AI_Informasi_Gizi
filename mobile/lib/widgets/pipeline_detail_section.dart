import 'dart:io';

import 'package:flutter/material.dart';

import '../data/models/analysis_result.dart';

class PipelineDetailSection extends StatelessWidget {
  const PipelineDetailSection({
    super.key,
    required this.result,
  });

  final FullAnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final det = result.detection;
    final ocr = result.ocr;
    final gem = result.assessment;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Icon(Icons.memory_rounded, color: scheme.primary),
        title: const Text(
          'Detail Proses AI (YOLO → OCR → Gemini)',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Total ${(result.totalElapsedMs / 1000).toStringAsFixed(2)} dtk • '
          '${det.usedFullImageFallback ? "Mode gambar penuh" : "YOLO ${(det.confidence * 100).toStringAsFixed(1)}%"}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _TimingChipRow(
            yoloMs: det.elapsedMs,
            ocrMs: ocr.elapsedMs,
            geminiMs: gem.elapsedMs,
          ),
          const SizedBox(height: 14),
          if (det.usedFullImageFallback)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: const Text(
                'Menggunakan gambar penuh (fallback) karena YOLO tidak mendeteksi kotak tabel secara otomatis.',
                style: TextStyle(fontSize: 12, color: Color(0xFF92400E)),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ImagePreviewTile(
                  title: 'Foto Asli',
                  child: Image.file(
                    File(result.originalImagePath),
                    height: 160,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ImagePreviewTile(
                  title: det.usedFullImageFallback
                      ? 'Input OCR (Penuh)'
                      : 'Potongan YOLO (${(det.confidence * 100).toStringAsFixed(1)}%)',
                  child: det.cropImageBytes.isNotEmpty
                      ? Image.memory(
                          det.cropImageBytes,
                          height: 160,
                          fit: BoxFit.contain,
                        )
                      : const SizedBox(
                          height: 160,
                          child: Center(child: Text('-')),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Teks Hasil OCR On-Device (${ocr.lineCount} baris):',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SelectableText(
              ocr.text,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Model LLM: ${gem.model} (via Backend Gateway)',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimingChipRow extends StatelessWidget {
  const _TimingChipRow({
    required this.yoloMs,
    required this.ocrMs,
    required this.geminiMs,
  });

  final double yoloMs;
  final double ocrMs;
  final double geminiMs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget pill(String label, double ms) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '$label: ${ms.round()} ms',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        pill('YOLO (On-Device)', yoloMs),
        pill('OCR (ML Kit)', ocrMs),
        pill('Gemini', geminiMs),
      ],
    );
  }
}

class _ImagePreviewTile extends StatelessWidget {
  const _ImagePreviewTile({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: child,
          ),
        ),
      ],
    );
  }
}
