import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

enum _DnsResult { unresolved, healthy, offline }

class DnsErrorScreen extends StatefulWidget {
  final List<String> hosts;
  const DnsErrorScreen._(this.hosts);

  static const authHosts = ['identitytoolkit.googleapis.com'];
  static const googleHosts = ['accounts.google.com', 'oauth2.googleapis.com'];
  static const authTimeout = Duration(seconds: 24);
  static const _channel = MethodChannel('zenhome/network_diagnostics');
  static Future<bool>? _active;

  @visibleForTesting
  static Future<List<InternetAddress>> Function(String) lookup =
      InternetAddress.lookup;

  static bool _networkFailure(Object error) {
    if (error is TimeoutException || error is SocketException) return true;
    if (error is FirebaseException) {
      return const {
        'network-request-failed',
        'unavailable',
        'deadline-exceeded',
      }.contains(error.code);
    }
    if (error is PlatformException) {
      return error.code == 'network_error' ||
          (error.code == 'sign_in_failed' &&
              RegExp(r'ApiException:\s*7\b').hasMatch(error.message ?? ''));
    }
    return error is http.ClientException &&
        RegExp(
          r'failed host lookup|handshake.*timed out|connection timed out',
          caseSensitive: false,
        ).hasMatch(error.message);
  }

  static Future<bool> _resolves(String host) async {
    try {
      return (await lookup(
        host,
      ).timeout(const Duration(seconds: 3))).isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }

  static Future<_DnsResult> _check(List<String> hosts) async {
    Map<String, Object?>? status;
    try {
      status = await _channel
          .invokeMapMethod<String, Object?>('getNetworkStatus')
          .timeout(const Duration(seconds: 2));
    } on MissingPluginException {
      // Other platforms use the control lookup below.
    } on PlatformException {
      // The OS could not report a network.
    } on TimeoutException {
      // Continue with the same bounded control lookup.
    }
    if (status?['hasNetwork'] == false || status?['isHubAp'] == true) {
      return _DnsResult.offline;
    }
    final resolved = await Future.wait(hosts.map(_resolves));
    if (resolved.every((ok) => ok)) return _DnsResult.healthy;
    if (status?['validated'] != true && !await _resolves('example.com')) {
      return _DnsResult.offline;
    }
    return _DnsResult.unresolved;
  }

  /// Called by a failed online action. The caller keeps its form and offers
  /// its original action again after the diagnostic page closes.
  static Future<bool> handle(
    BuildContext context,
    Object error, {
    Iterable<String> hosts = authHosts,
  }) {
    if (kIsWeb || !context.mounted || !_networkFailure(error)) {
      return Future.value(false);
    }
    final domains = hosts
        .where(
          (host) =>
              host.isNotEmpty &&
              InternetAddress.tryParse(host) == null &&
              host.contains('.'),
        )
        .toSet()
        .toList();
    if (domains.isEmpty) {
      return Future.value(false);
    }
    return _active ??= _present(
      context,
      domains,
    ).whenComplete(() => _active = null);
  }

  static Future<bool> _present(BuildContext context, List<String> hosts) async {
    final origin = ModalRoute.of(context);
    if (await _check(hosts) != _DnsResult.unresolved ||
        !context.mounted ||
        origin?.isCurrent == false) {
      return false;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/network/dns'),
        builder: (_) => DnsErrorScreen._(hosts),
      ),
    );
    return true;
  }

  @override
  State<DnsErrorScreen> createState() => _DnsErrorScreenState();
}

class _DnsErrorScreenState extends State<DnsErrorScreen> {
  bool _checking = false;
  String? _status;

  Future<void> _retry() async {
    setState(() => _checking = true);
    final result = await DnsErrorScreen._check(widget.hosts);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _status = switch (result) {
        _DnsResult.healthy => context.l10n.dns_recovered,
        _DnsResult.offline => context.l10n.dns_no_network,
        _DnsResult.unresolved => context.l10n.dns_still_unavailable,
      };
    });
  }

  Future<void> _settings() async {
    try {
      if (await DnsErrorScreen._channel
              .invokeMethod<bool>('openNetworkSettings')
              .timeout(const Duration(seconds: 3)) ==
          true) {
        return;
      }
    } on Exception {
      // Offer the manual settings path when the settings activity is absent.
    }
    if (mounted) {
      setState(() => _status = context.l10n.dns_settings_unavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ZenGlassContainer.lightweight(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.dns_outlined,
                      size: 36,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.dns_error_title,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(l.dns_error_body),
                    if (_status != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(_status!),
                        ),
                      ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _checking ? null : _retry,
                      child: Text(l.dns_check_again),
                    ),
                    if (!kIsWeb &&
                        defaultTargetPlatform == TargetPlatform.android)
                      TextButton(
                        onPressed: _settings,
                        child: Text(l.dns_open_settings),
                      ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l.dns_return),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
