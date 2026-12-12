import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/server_url.dart';

void main() {
  test('prepends http scheme and strips trailing slash', () {
    final res = normalizeServerUrl('192.168.1.10:8000/');
    expect(res.isValid, isTrue);
    expect(res.normalized, 'http://192.168.1.10:8000');
  });

  test('accepts https URLs', () {
    final res = normalizeServerUrl('https://nutriscan.example.com');
    expect(res.isValid, isTrue);
    expect(res.normalized, 'https://nutriscan.example.com');
  });

  test('rejects empty, whitespace, paths, and queries', () {
    expect(normalizeServerUrl('').isValid, isFalse);
    expect(normalizeServerUrl('http://10.0.2.2:8000 /api').isValid, isFalse);
    expect(normalizeServerUrl('http://10.0.2.2:8000/api/v1').isValid, isFalse);
    expect(normalizeServerUrl('http://10.0.2.2:8000?a=1').isValid, isFalse);
  });

  group('resolveInitialServerUrl', () {
    test('prioritizes --dart-define API_BASE_URL over saved URL', () {
      expect(
        resolveInitialServerUrl(
          definedUrl: 'http://192.168.21.102:8001/',
          savedUrl: 'http://10.0.2.2:8000',
        ),
        'http://192.168.21.102:8001',
      );
    });

    test('falls back to saved URL when --dart-define is empty', () {
      expect(
        resolveInitialServerUrl(
          definedUrl: '',
          savedUrl: 'http://192.168.1.50:8000',
        ),
        'http://192.168.1.50:8000',
      );
    });

    test('falls back to emulator default when both are empty', () {
      expect(
        resolveInitialServerUrl(definedUrl: '', savedUrl: null),
        kDefaultEmulatorServerUrl,
      );
    });
  });
}
