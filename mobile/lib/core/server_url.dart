const String kDefaultEmulatorServerUrl = 'http://10.0.2.2:8000';

/// Server URL injected at compile/run time via:
/// `flutter run --dart-define=API_BASE_URL=http://<IP>:<PORT>`
const String kDefinedServerUrl = String.fromEnvironment('API_BASE_URL');

class ServerUrlValidation {
  const ServerUrlValidation({this.normalized, this.error});

  final String? normalized;
  final String? error;

  bool get isValid => normalized != null && error == null;
}

/// Validates and normalizes a backend Gateway base URL (scheme + host + optional port).
ServerUrlValidation normalizeServerUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return const ServerUrlValidation(error: 'URL server tidak boleh kosong.');
  }
  if (trimmed.contains(RegExp(r'\s'))) {
    return const ServerUrlValidation(
      error: 'URL server tidak boleh mengandung spasi.',
    );
  }

  final withScheme =
      trimmed.startsWith('http://') || trimmed.startsWith('https://')
          ? trimmed
          : 'http://$trimmed';

  final uri = Uri.tryParse(withScheme);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    return const ServerUrlValidation(
      error: 'Format URL tidak valid. Contoh: http://10.0.2.2:8000',
    );
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') {
    return const ServerUrlValidation(
      error: 'URL harus menggunakan http:// atau https://',
    );
  }
  if (uri.hasQuery || uri.hasFragment) {
    return const ServerUrlValidation(
      error: 'Masukkan alamat dasar server saja tanpa query atau fragment.',
    );
  }
  final cleanPath = uri.path.replaceAll(RegExp(r'/+$'), '');
  if (cleanPath.isNotEmpty) {
    return const ServerUrlValidation(
      error: 'Masukkan alamat dasar server saja tanpa path tambahan.',
    );
  }

  final portPart = uri.hasPort ? ':${uri.port}' : '';
  return ServerUrlValidation(normalized: '${uri.scheme}://${uri.host}$portPart');
}

/// Resolves the startup backend URL with priority:
/// 1. `--dart-define=API_BASE_URL=...` (when provided and valid)
/// 2. Saved URL in SharedPreferences (when valid)
/// 3. Default Android Emulator localhost (`http://10.0.2.2:8000`)
String resolveInitialServerUrl({
  String? savedUrl,
  String definedUrl = kDefinedServerUrl,
}) {
  if (definedUrl.trim().isNotEmpty) {
    final definedCheck = normalizeServerUrl(definedUrl);
    if (definedCheck.isValid) {
      return definedCheck.normalized!;
    }
  }
  if (savedUrl != null && savedUrl.trim().isNotEmpty) {
    final savedCheck = normalizeServerUrl(savedUrl);
    if (savedCheck.isValid) {
      return savedCheck.normalized!;
    }
  }
  return kDefaultEmulatorServerUrl;
}
