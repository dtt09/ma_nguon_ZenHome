import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

/// A display hint only. Never use this header to identify a person or authorize a command.
String? clientModel(String platform, String model) {
  if (platform != 'Android' && platform != 'iOS') return null;
  final value = model.trim().replaceAll(RegExp(r' +'), ' ');
  if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9 ,._()+-]{0,43}$').hasMatch(value) ||
      RegExp(r'(?:\d[\s().-]*){9}|[A-Za-z0-9_-]{24,}').hasMatch(value)) {
    return null;
  }
  return '$platform $value';
}

Future<String?> _readModel() async {
  if (Platform.isAndroid) {
    final info = await DeviceInfoPlugin().androidInfo;
    final maker = info.manufacturer.trim();
    final model = info.model.trim();
    final label = model.toLowerCase().startsWith(maker.toLowerCase())
        ? model
        : '$maker $model';
    return clientModel('Android', label);
  }
  if (Platform.isIOS) {
    final info = await DeviceInfoPlugin().iosInfo;
    return clientModel('iOS', info.utsname.machine);
  }
  return null;
}

class ActivityClient extends http.BaseClient {
  ActivityClient(this._inner, {Future<String?> Function()? model})
    : _model = model ?? _readModel;

  final http.Client _inner;
  final Future<String?> Function() _model;
  Future<String?>? _cached;

  Future<String?> _hint() async {
    try {
      return await _model().timeout(const Duration(milliseconds: 350));
    } catch (_) {
      // Optional reporting must not make device commands fail.
      return null;
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final uri = request.url;
    if (uri.isScheme('https') &&
        uri.userInfo.isEmpty &&
        const {'POST', 'PUT', 'PATCH', 'DELETE'}.contains(request.method) &&
        RegExp(
          r'^/api/v1/(devices|users|scenes|schedules|timers|hub|alerts|backup)($|/)',
        ).hasMatch(uri.path) &&
        (request.headers['Authorization'] ?? '').startsWith('Bearer ')) {
      final hint = await (_cached ??= _hint());
      if (hint != null) {
        request.headers['X-ZenHome-Client'] = hint;
        request.followRedirects = false;
      }
    }
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
