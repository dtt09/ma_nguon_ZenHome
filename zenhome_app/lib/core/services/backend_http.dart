import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'activity_client.dart';

const _devCa = String.fromEnvironment('ZENHOME_LAN_CA_BASE64');
const _serverUrl = String.fromEnvironment('ZENHOME_SERVER_URL');

/// A development build can direct backend requests to its own HTTPS origin.
Uri? get developmentBackend {
  if (_devCa.isEmpty) return null;
  final origin = Uri.parse(_serverUrl);
  if (!origin.isScheme('https') ||
      origin.host.isEmpty ||
      origin.userInfo.isNotEmpty ||
      origin.hasQuery ||
      origin.hasFragment ||
      (origin.path.isNotEmpty && origin.path != '/')) {
    throw const FormatException('ZENHOME_SERVER_URL must be an HTTPS origin.');
  }
  return Uri.parse(origin.origin);
}

final http.Client backendHttp = createBackendHttpClient();

http.Client createBackendHttpClient() {
  final origin = developmentBackend;
  if (origin == null) return ActivityClient(http.Client());
  final context = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(base64Decode(_devCa));
  return ActivityClient(
    _BackendClient(
      origin,
      IOClient(HttpClient(context: context)),
      http.Client(),
    ),
  );
}

class _BackendClient extends http.BaseClient {
  _BackendClient(this.origin, this.local, this.public);
  final Uri origin;
  final http.Client local;
  final http.Client public;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final uri = request.url;
    if (uri.isScheme('https') &&
        uri.userInfo.isEmpty &&
        uri.origin == origin.origin) {
      // The private root and the request headers belong to this origin only.
      request.followRedirects = false;
      return local.send(request);
    }
    return public.send(request);
  }

  @override
  void close() {
    local.close();
    public.close();
  }
}
