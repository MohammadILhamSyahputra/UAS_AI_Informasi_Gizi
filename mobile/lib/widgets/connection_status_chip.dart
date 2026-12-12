import 'package:flutter/material.dart';

import '../logic/analysis_controller.dart';

class ConnectionStatusChip extends StatelessWidget {
  const ConnectionStatusChip({
    super.key,
    required this.status,
    required this.onTap,
  });

  final ConnectionStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon, String label) = switch (status) {
      ConnectionStatus.connected => (
          const Color(0xFFECFDF5),
          const Color(0xFF065F46),
          Icons.cloud_done_outlined,
          'Gateway Aktif',
        ),
      ConnectionStatus.apiKeyMissing => (
          const Color(0xFFFFFBEB),
          const Color(0xFF92400E),
          Icons.key_off_outlined,
          'API Key Kosong',
        ),
      ConnectionStatus.checking => (
          const Color(0xFFF1F5F9),
          const Color(0xFF475569),
          Icons.sync,
          'Memeriksa...',
        ),
      ConnectionStatus.offline => (
          const Color(0xFFFEF2F2),
          const Color(0xFF991B1B),
          Icons.cloud_off_outlined,
          'Gateway Offline',
        ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: fg.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
