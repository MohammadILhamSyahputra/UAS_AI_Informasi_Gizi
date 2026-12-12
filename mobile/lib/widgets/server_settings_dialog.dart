import 'package:flutter/material.dart';

import '../core/server_url.dart';
import '../logic/analysis_controller.dart';

class ServerSettingsDialog extends StatefulWidget {
  const ServerSettingsDialog({
    super.key,
    required this.controller,
  });

  final AnalysisController controller;

  @override
  State<ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<ServerSettingsDialog> {
  late final TextEditingController _urlController;
  String? _validationError;
  bool _testing = false;
  String? _testMessage;
  bool? _testSuccess;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.controller.serverUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final check = normalizeServerUrl(_urlController.text);
    if (!check.isValid) {
      setState(() {
        _validationError = check.error;
        _testMessage = null;
        _testSuccess = null;
      });
      return;
    }

    setState(() {
      _validationError = null;
      _testing = true;
      _testMessage = null;
      _testSuccess = null;
    });

    final ok = await widget.controller.checkConnection(
      overrideUrl: check.normalized!,
    );
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testSuccess = ok;
      _testMessage = widget.controller.connectionMessage;
    });
  }

  Future<void> _save() async {
    final check = normalizeServerUrl(_urlController.text);
    if (!check.isValid) {
      setState(() => _validationError = check.error);
      return;
    }
    await widget.controller.updateServerUrl(check.normalized!);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Pengaturan Gemini Gateway'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'YOLO dan OCR berjalan langsung di HP Android. Backend hanya digunakan sebagai Gateway aman ke Gemini API.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'URL Server Backend',
                hintText: kDefaultEmulatorServerUrl,
                errorText: _validationError,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (kDefinedServerUrl.trim().isNotEmpty &&
                    normalizeServerUrl(kDefinedServerUrl).isValid)
                  ActionChip(
                    avatar: const Icon(Icons.terminal, size: 16),
                    label: const Text('Default Build (--dart-define)'),
                    onPressed: () {
                      _urlController.text =
                          normalizeServerUrl(kDefinedServerUrl).normalized!;
                      setState(() => _validationError = null);
                    },
                  ),
                ActionChip(
                  avatar: const Icon(Icons.phone_android, size: 16),
                  label: const Text('Emulator (10.0.2.2)'),
                  onPressed: () {
                    _urlController.text = kDefaultEmulatorServerUrl;
                    setState(() => _validationError = null);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'HP Fisik: gunakan http://<IP-LAN-komputer>:8000 pada jaringan Wi-Fi yang sama.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            if (_testMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (_testSuccess == true)
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _testMessage!,
                  style: TextStyle(
                    fontSize: 12,
                    color: (_testSuccess == true)
                        ? const Color(0xFF065F46)
                        : const Color(0xFF991B1B),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _testing ? null : _testConnection,
          child: _testing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Uji Koneksi'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(
            minimumSize: const Size(84, 40),
          ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
