import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:zenhome_app/core/providers/mqtt_provider.dart';

import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/animations/animated_counting_number.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  static const _lookupTimeout = Duration(seconds: 5);
  String? _city;
  String _status = 'fetching_gps';
  String _outdoorTemp = '--';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _getWeatherFromGPS();
    });
  }

  Future<void> _getWeatherFromGPS({bool requestAccess = false}) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _city = null;
      _outdoorTemp = '--';
      _status = 'fetching_gps';
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled().timeout(
        _lookupTimeout,
      );
      if (!mounted) return;
      if (!enabled) {
        _status = 'gps_disabled';
        return;
      }

      // A passive card may use an existing grant. Only an explicit refresh
      // can launch the OS permission dialog.
      var permission = await Geolocator.checkPermission().timeout(
        _lookupTimeout,
      );
      if (!mounted) return;
      if (requestAccess && permission == LocationPermission.denied) {
        try {
          permission = await Geolocator.requestPermission().timeout(
            const Duration(seconds: 30),
            onTimeout: () => LocationPermission.denied,
          );
        } on Exception {
          permission = LocationPermission.denied;
        }
        if (!mounted) return;
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        _status = 'gps_denied';
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: _lookupTimeout,
        ),
      ).timeout(_lookupTimeout);
      if (!mounted) return;

      String? city;
      try {
        final places = await geocoding
            .placemarkFromCoordinates(position.latitude, position.longitude)
            .timeout(_lookupTimeout);
        if (places.isNotEmpty) {
          final place = places.first;
          city =
              [
                    place.locality,
                    place.subAdministrativeArea,
                    place.administrativeArea,
                  ]
                  .whereType<String>()
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .firstOrNull;
        }
      } on Exception {
        // The forecast can still use coordinates without a locality name.
      }
      if (!mounted) return;
      setState(() {
        _city = city;
        _status = 'gps_unknown';
      });

      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=${position.latitude}&longitude=${position.longitude}&current_weather=true',
      );
      final response = await http.get(url).timeout(_lookupTimeout);
      if (mounted && response.statusCode == 200) {
        if (jsonDecode(response.body) case {
          'current_weather': {'temperature': num temp},
        } when temp.isFinite) {
          setState(() => _outdoorTemp = temp.round().toString());
        }
      }
    } on Exception {
      _status = 'gps_unknown';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ZenGlassCard.lightweight(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 0, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.mapPin,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _city ?? context.tr(_status),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(
                  context,
                ).refreshIndicatorSemanticLabel,
                onPressed: _isLoading
                    ? null
                    : () => _getWeatherFromGPS(requestAccess: true),
                icon: AnimatedRotation(
                  turns: _isLoading ? 0.5 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: const Icon(LucideIcons.refreshCw, size: 19),
                ),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, bounds) {
              final indoor = Consumer(
                builder: (context, ref, _) => _TemperatureReading(
                  label: context.tr('temp_indoor'),
                  raw: ref.watch(mqttIndoorTempProvider),
                  icon: LucideIcons.house,
                  warnWhenHot: true,
                ),
              );
              final outdoor = _TemperatureReading(
                label: context.tr('temp_outdoor'),
                raw: _outdoorTemp,
                icon: LucideIcons.cloud,
              );
              final minReadingWidth =
                  40 + MediaQuery.textScalerOf(context).scale(100);
              if (bounds.maxWidth < 2 * minReadingWidth + 12) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [indoor, const SizedBox(height: 8), outdoor],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: indoor),
                  const SizedBox(width: 12),
                  Expanded(child: outdoor),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TemperatureReading extends StatelessWidget {
  const _TemperatureReading({
    required this.label,
    required this.raw,
    required this.icon,
    this.warnWhenHot = false,
  });

  final String label;
  final String raw;
  final IconData icon;
  final bool warnWhenHot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = double.tryParse(raw);
    final valid = value != null && value.isFinite;
    final warning = warnWhenHot && valid && value >= 50;
    final color = warning
        ? theme.colorScheme.error
        : theme.colorScheme.onSurface;
    final style = theme.textTheme.titleMedium?.copyWith(
      color: color,
      fontWeight: FontWeight.w700,
    );
    return Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        Text(label, style: theme.textTheme.bodySmall),
        Wrap(
          spacing: 1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (valid)
              AnimatedCountingNumber(
                number: value,
                fractionDigits: raw.contains('.') ? 1 : 0,
                style: style,
              )
            else
              Text(raw, style: style),
            Text('°C', style: theme.textTheme.bodySmall),
            if (warning)
              Icon(LucideIcons.triangleAlert, size: 16, color: color),
          ],
        ),
      ],
    );
  }
}
