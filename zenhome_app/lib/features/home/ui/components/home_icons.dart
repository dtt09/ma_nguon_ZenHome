import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/models/smart_config.dart';

/// Icon identifiers come from the device configuration, not the relay state.
abstract final class HomeIcons {
  static IconData device(String? id) => switch (id?.trim().toLowerCase()) {
    'light' ||
    'lamp' ||
    'lightbulb' ||
    'lightbulb_rounded' => LucideIcons.lightbulb,
    'fan' || 'mode_fan_off' => LucideIcons.fan,
    'moon' || 'bedtime_rounded' => LucideIcons.moon,
    'pump' || 'water' || 'water_drop' => LucideIcons.droplet,
    'power' || 'socket' || 'plug' => LucideIcons.plugZap,
    'ac' || 'air_conditioner' => LucideIcons.wind,
    'tv' => LucideIcons.tv,
    _ => LucideIcons.boxes,
  };

  static IconData selection(
    List<String> topics,
    Iterable<DeviceConfig> devices,
  ) {
    if (topics.isEmpty) return LucideIcons.boxes;
    if (topics.length != 1) return LucideIcons.layoutGrid;
    final id = topics.single.split('/').last;
    return device(devices.where((item) => item.id == id).firstOrNull?.icon);
  }

  static const scenes = <String, IconData>{
    'auto_awesome': LucideIcons.sparkles,
    'book': LucideIcons.bookOpen,
    'power_settings_new': LucideIcons.power,
    'movie': LucideIcons.clapperboard,
    'dinner_dining': LucideIcons.utensilsCrossed,
    'sports_esports': LucideIcons.gamepad2,
    'nights_stay': LucideIcons.moonStar,
    'work': LucideIcons.briefcaseBusiness,
    'music_note': LucideIcons.music2,
    'fitness_center': LucideIcons.dumbbell,
    'coffee': LucideIcons.coffee,
    'local_bar': LucideIcons.martini,
    'directions_run': LucideIcons.footprints,
    'home_filled': LucideIcons.house,
  };

  static IconData scene(String id) => id == 'nightlight'
      ? LucideIcons.moonStar
      : scenes[id] ?? LucideIcons.sparkles;

  static String sceneId(IconData icon) => scenes.entries
      .firstWhere(
        (entry) => entry.value == icon,
        orElse: () => scenes.entries.first,
      )
      .key;

  /// Only suggest a glyph for legacy/default artwork. Never rewrite the record
  /// or override a specific icon chosen in the scene editor.
  static IconData scenePreview({
    required IconData icon,
    required String name,
    required Iterable<Object?> actions,
    String? originalId,
  }) {
    final generic =
        icon == LucideIcons.sparkles &&
        (originalId == null || originalId == 'auto_awesome');
    final legacyOff =
        originalId == 'nightlight' &&
        const {
          'tắt tất cả',
          'all off',
          'turn everything off',
        }.contains(name.trim().toLowerCase());
    if (!generic && !legacyOff) return icon;
    if (actions.isNotEmpty && actions.every((value) => value == '0')) {
      return LucideIcons.power;
    }
    if (generic &&
        const {
          'đọc sách',
          'đọc truyện',
          'read',
          'reading',
        }.contains(name.trim().toLowerCase())) {
      return LucideIcons.bookOpen;
    }
    return icon;
  }
}
