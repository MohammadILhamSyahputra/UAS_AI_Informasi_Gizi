import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../logic/analysis_controller.dart';
import '../widgets/analysis_error_card.dart';
import '../widgets/analysis_progress_panel.dart';
import '../widgets/connection_status_chip.dart';
import '../widgets/photo_picker_area.dart';
import '../widgets/server_settings_dialog.dart';
import 'evaluation_screen.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
  });

  final AnalysisController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();

  AnalysisController get _controller => widget.controller;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 2560,
        maxHeight: 2560,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      if (picked == null || !mounted) return;
      _controller.setSelectedImage(picked.path);
    } on PlatformException catch (e) {
      if (!mounted) return;
      final message = e.code == 'camera_access_denied'
          ? 'Izin kamera ditolak. Aktifkan izin kamera di Pengaturan Android untuk memfoto produk.'
          : 'Gagal memilih foto: ${e.message ?? e.code}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _runAnalysis({bool forceFullImage = false}) async {
    final result = await _controller.analyze(forceFullImage: forceFullImage);
    if (result == null || !mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(result: result),
      ),
    );
  }

  Future<void> _openServerSettings() async {
    await showDialog<void>(
      context: context,
      builder: (_) => ServerSettingsDialog(controller: _controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final hasPhoto = _controller.selectedImagePath != null;
        final isAnalyzing = _controller.isAnalyzing;

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.health_and_safety_outlined, size: 24),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'NutriScan',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            actions: [
              ConnectionStatusChip(
                status: _controller.connectionStatus,
                onTap: _openServerSettings,
              ),
              IconButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const EvaluationScreen(),
                    ),
                  );
                },
                tooltip: 'Evaluasi Model (YOLO & LLM)',
                icon: const Icon(Icons.analytics_outlined),
              ),
              IconButton(
                onPressed: _openServerSettings,
                tooltip: 'Pengaturan Server Gateway',
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Foto tabel Informasi Nilai Gizi produk. YOLO & OCR berjalan langsung di HP, lalu Gemini menganalisa kelayakan konsumsinya.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurface,
                                    height: 1.4,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PhotoPickerArea(
                  imagePath: _controller.selectedImagePath,
                  enabled: !isAnalyzing,
                  onPickCamera: () => _pickImage(ImageSource.camera),
                  onPickGallery: () => _pickImage(ImageSource.gallery),
                  onClear: _controller.clearSelection,
                ),
                const SizedBox(height: 16),
                if (isAnalyzing)
                  AnalysisProgressPanel(stages: _controller.stages)
                else ...[
                  FilledButton.icon(
                    onPressed: hasPhoto ? () => _runAnalysis() : null,
                    icon: const Icon(Icons.analytics_outlined),
                    label: const Text('Analisa Nilai Gizi'),
                  ),
                  if (_controller.failure != null) ...[
                    const SizedBox(height: 16),
                    AnalysisErrorCard(
                      failure: _controller.failure!,
                      onRetry: () => _runAnalysis(),
                      onUseFullImage: _controller.failure!.allowFullImageFallback
                          ? () => _runAnalysis(forceFullImage: true)
                          : null,
                      onOpenSettings: _openServerSettings,
                    ),
                  ],
                  if (_controller.lastResult != null) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ResultScreen(result: _controller.lastResult!),
                          ),
                        );
                      },
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Lihat Hasil Analisa Terakhir'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
