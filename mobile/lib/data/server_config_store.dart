import 'package:shared_preferences/shared_preferences.dart';

import '../core/server_url.dart';

abstract class ServerConfigStore {
  Future<String> loadServerUrl();
  Future<void> saveServerUrl(String url);
}

class SharedPrefsServerConfigStore implements ServerConfigStore {
  static const String _key = 'nutriscan_gateway_url';
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  @override
  Future<String> loadServerUrl() async {
    final saved = await _prefs.getString(_key);
    return resolveInitialServerUrl(savedUrl: saved);
  }

  @override
  Future<void> saveServerUrl(String url) async {
    await _prefs.setString(_key, url);
  }
}
