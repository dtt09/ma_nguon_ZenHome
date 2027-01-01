import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:zenhome_app/core/providers/mqtt_provider.dart';

import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';

class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  String _currentCity = '';
  String _outdoorTemp = '--';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _currentCity = context.tr('fetching_gps');
        });
        _getWeatherFromGPS();
      }
    });
  }

  Future<void> _getWeatherFromGPS() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _currentCity = context.tr('gps_disabled');
            _isLoading = false;
          });
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _currentCity = context.tr('gps_denied');
            _isLoading = false;
          });
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );

      if (!mounted) return;
      String unknownLoc = context.tr('gps_unknown');
      try {
        List<geocoding.Placemark> placemarks = await geocoding
            .placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          geocoding.Placemark place = placemarks[0];
          String loc =
              place.locality ??
              place.subAdministrativeArea ??
              place.administrativeArea ??
              unknownLoc;
          if (loc.isEmpty) loc = unknownLoc;
          if (mounted) setState(() => _currentCity = loc);
        } else if (mounted) {
          setState(() => _currentCity = unknownLoc);
        }
      } catch (e) {
        if (mounted) setState(() => _currentCity = unknownLoc);
      }

      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=${position.latitude}&longitude=${position.longitude}&current_weather=true',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _outdoorTemp = '${data['current_weather']['temperature'].round()}';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _outdoorTemp = '--';
          if (_currentCity == context.tr('fetching_gps')) {
            _currentCity = context.tr('gps_unknown');
          }
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => WeatherSummaryStrip(
    city: _currentCity,
    temperature: _outdoorTemp,
    loading: _isLoading,
    onRefresh: _getWeatherFromGPS,
  );
}

/// Only the indoor reading subscribes to telemetry. GPS and the network request
/// remain in WeatherCard so a temperature change cannot restart location work.
class WeatherSummaryStrip extends StatelessWidget {
  const WeatherSummaryStrip({
    super.key,
    required this.city,
    required this.temperature,
    required this.loading,
    required this.onRefresh,
  });
  final String city, temperature;
  final bool loading;
  final VoidCallback onRefresh;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return RepaintBoundary(
      child: ZenSurface(
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: MediaQuery.sizeOf(context).height <= 500 ? 4 : 10,
        ),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final indoor = Consumer(
              builder: (context, ref, _) => _TemperatureReading(
                icon: LucideIcons.house,
                label: context.tr('temp_indoor'),
                tone: ZenTone(c.accentOnSoft, c.accentSoft),
                raw: ref.watch(mqttIndoorTempProvider),
                warnWhenHot: true,
              ),
            );
            final outdoor = Tooltip(
              message: context.l10n.uiRefreshWeather,
              child: Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: loading ? null : onRefresh,
                  child: _TemperatureReading(
                    icon: LucideIcons.cloud,
                    loading: loading,
                    tone: c.warning,
                    label: city.isEmpty ? context.tr('temp_outdoor') : city,
                    raw: temperature,
                  ),
                ),
              ),
            );
            final stack =
                bounds.maxWidth <
                97 + MediaQuery.textScalerOf(context).scale(186);
            if (stack) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [indoor, const Divider(height: 16), outdoor],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: indoor),
                Container(
                  width: 1,
                  height: 32,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  color: c.borderSubtle,
                ),
                Expanded(child: outdoor),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TemperatureReading extends StatelessWidget {
  const _TemperatureReading({
    required this.icon,
    required this.tone,
    required this.label,
    required this.raw,
    this.warnWhenHot = false,
    this.loading = false,
  });
  final IconData icon;
  final ZenTone tone;
  final String label, raw;
  final bool warnWhenHot, loading;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final value = double.tryParse(raw);
    final valid = value != null && value.isFinite;
    final warning = warnWhenHot && valid && value >= 50;
    final visual = warning ? c.danger : tone;
    final color = warning ? visual.ink : c.textPrimary;
    final main = text.titleMedium!.tabular.copyWith(
      color: color,
      fontWeight: FontWeight.w700,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: visual.fill,
              borderRadius: BorderRadius.circular(13),
            ),
            child: AnimatedOpacity(
              opacity: loading ? .68 : 1,
              duration: ZenMotion.of(context),
              child: Icon(icon, size: 19, color: visual.ink),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      valid
                          ? value.toStringAsFixed(
                              value == value.truncateToDouble() ? 0 : 1,
                            )
                          : '–',
                      style: main,
                    ),
                    Text('°C', style: main.copyWith(fontSize: 14)),
                    if (warning)
                      Icon(LucideIcons.triangleAlert, size: 16, color: color),
                  ],
                ),
                Text(
                  label,
                  style: text.bodySmall!.copyWith(
                    color: c.textMuted,
                    fontSize: 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
