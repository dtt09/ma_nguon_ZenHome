import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A device-local appearance option. The chosen value also works in a session
/// where persistent storage is unavailable.
class ZenGlassPreference extends ValueNotifier<bool> {
  ZenGlassPreference() : super(true);
  static const storageKey = 'zenhome.ui.frostedGlass';
  static final shared = ZenGlassPreference()..restore();

  int _revision = 0;

  Future<void> restore() async {
    final revision = _revision;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (revision == _revision) {
        value = prefs.getBool(storageKey) ?? true;
      }
    } catch (_) {
      // The setting is cosmetic and must never hold up the first frame.
    }
  }

  Future<bool> setEnabled(bool enabled) async {
    final revision = ++_revision;
    value = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (revision != _revision) return true;
      return await prefs.setBool(storageKey, enabled);
    } catch (_) {
      return false;
    }
  }
}
