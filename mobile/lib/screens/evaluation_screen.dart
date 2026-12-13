import 'package:flutter/material.dart';

class EvaluationScreen extends StatelessWidget {
  const EvaluationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Evaluasi Model AI',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _SectionCard(
              icon: Icons.center_focus_strong_outlined,
              title: '1. Evaluasi Deteksi Objek (YOLOv11n)',
              subtitle:
                  'Model: yolo11n.pt • Epoch: 50 • imgsz: 512 • Kelas: informasi_nilai_gizi\nDataset: 102 Train, 20 Valid, 14 Test',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          label: 'mAP@0.5',
                          value: '99.50%',
                          raw: '0.9950',
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'Precision',
                          value: '98.80%',
                          raw: '0.9880',
                          color: scheme.tertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          label: 'Recall',
                          value: '100.00%',
                          raw: '1.0000',
                          color: Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'mAP@0.5:0.95',
                          value: '96.12%',
                          raw: '0.9612',
                          color: scheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              icon: Icons.psychology_outlined,
              title: '2. Evaluasi Keluaran LLM (Gemini 2.5 Flash)',
              subtitle:
                  'Penilaian kualitatif terstruktur terhadap 3 variasi prompt pada teks hasil OCR tabel Informasi Nilai Gizi.',
              child: Column(
                children: [
                  _PromptEvalTile(
                    title: 'Prompt 1 — Zero-shot Sederhana',
                    badge: 'Kurang',
                    badgeColor: Colors.orange.shade700,
                    details:
                        '• Format JSON: Tidak terstruktur (narasi bebas)\n'
                        '• Akurasi & Skor: Skor tidak konsisten antar percobaan\n'
                        '• Saran Konsumsi: Terlalu umum tanpa sorotan zat gizi',
                  ),
                  const SizedBox(height: 10),
                  _PromptEvalTile(
                    title: 'Prompt 2 — Structured JSON',
                    badge: 'Baik',
                    badgeColor: scheme.secondary,
                    details:
                        '• Format JSON: Konsisten sesuai skema\n'
                        '• Akurasi & Skor: Cukup akurat membaca angka OCR\n'
                        '• Saran Konsumsi: Belum mengacu pada batas aman harian',
                  ),
                  const SizedBox(height: 10),
                  _PromptEvalTile(
                    title: 'Prompt 3 — Role Ahli Gizi + Aturan AKG + JSON',
                    badge: 'Terbaik (Aktif)',
                    badgeColor: Colors.green.shade700,
                    details:
                        '• Format JSON: Valid & siap dirender aplikasi\n'
                        '• Akurasi & Skor: Tinggi, mampu menangani noise OCR\n'
                        '• Saran Konsumsi: Jelas, menyoroti gula, garam, & lemak',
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.raw,
    required this.color,
  });

  final String label;
  final String value;
  final String raw;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            'Skor: $raw',
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PromptEvalTile extends StatelessWidget {
  const _PromptEvalTile({
    required this.title,
    required this.badge,
    required this.badgeColor,
    required this.details,
  });

  final String title;
  final String badge;
  final Color badgeColor;
  final String details;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            details,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

