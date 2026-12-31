import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/utils/reauth_helper.dart';
import 'package:zenhome_app/core/services/session_manager.dart';

class LoggedDevicesScreen extends StatefulWidget {
  const LoggedDevicesScreen({super.key});

  @override
  State<LoggedDevicesScreen> createState() => _LoggedDevicesScreenState();
}

class _LoggedDevicesScreenState extends State<LoggedDevicesScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  String _currentDeviceId = '';
  String? _username;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _sessions;
  bool _loadFailed = false;
  bool _isTrustRequested = false;

  @override
  void initState() {
    super.initState();
    _fetchCurrentDeviceId();
    _fetchUsername();
  }

  Future<void> _fetchUsername() async {
    if (_loadFailed) setState(() => _loadFailed = false);
    try {
      final current = user;
      final primary = current == null
          ? null
          : await HomeAccessService.findPrimary(current.uid);
      if (!mounted) return;
      if (primary != null) {
        setState(() {
          _username = primary.id;
          _sessions = FirebaseFirestore.instance
              .collection('users')
              .doc(_username)
              .collection('sessions')
              .orderBy('lastAccess', descending: true)
              .snapshots();
        });
        return;
      }
    } catch (_) {
      // Keep account identifiers out of the error shown to the user.
    }
    if (mounted) setState(() => _loadFailed = true);
  }

  Future<void> _fetchCurrentDeviceId() async {
    String deviceId = 'unknown_id';
    try {
      deviceId = await SessionManager.getUniqueDeviceId();
    } catch (e) {
      debugPrint("Error fetching device ID: $e");
    }

    if (mounted) {
      setState(() {
        _currentDeviceId = deviceId;
      });
    }
  }

  void _revokeSession(String deviceId, String deviceName) async {
    if (user == null) return;

    final String displayDevice = deviceName.isNotEmpty
        ? deviceName
        : context.tr('unknown_device');

    final confirm =
        await AppSheet.show<bool>(
          context,
          (ctx) => AppSheet(
            title: context.tr('logout_device_title'),
            icon: LucideIcons.logOut,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context
                      .tr('confirm_kick_device')
                      .replaceAll('{device}', displayDevice),
                ),
                const SizedBox(height: 18),
                DestructiveButton(
                  label: context.tr('btn_kick_device'),
                  icon: LucideIcons.logOut,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(context.tr('btn_cancel')),
                ),
              ],
            ),
          ),
        ) ??
        false;
    if (confirm) {
      if (!mounted) return;
      bool isReauthed = await ReauthHelper.reauthenticate(
        context,
        reason: context.tr('reason_kick_device'),
      );
      if (!isReauthed) return;

      if (!mounted) return;
      LoadingOverlay.show(context);
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_username)
            .collection('sessions')
            .doc(deviceId)
            .update({'isActive': false, 'fcmToken': FieldValue.delete()});

        LoadingOverlay.hide();
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('toast_success'),
            context.tr('msg_kick_success'),
          );
        }
      } catch (e) {
        LoadingOverlay.hide();
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_kick_failed'),
            isError: true,
          );
        }
      }
    }
  }

  void _requestTrust(String deviceName) async {
    if (_username == null || _isTrustRequested) return;
    setState(() {
      _isTrustRequested = true;
    });
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_username)
          .collection('alerts')
          .add({
            'type': 'trust_request',
            'deviceName': deviceName,
            'deviceId': _currentDeviceId,
            'timestamp': FieldValue.serverTimestamp(),
          });
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.tr('msg_trust_req_sent'),
        );
      }
    } catch (e) {
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_trust_req_failed'),
          isError: true,
        );
        setState(() {
          _isTrustRequested = false;
        });
      }
    }
  }

  Widget _error() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: ErrorState(
        title: context.l10n.uiSessionsUnavailable,
        message: context.l10n.uiSessionsRetry,
        retryLabel: context.l10n.uiRetry,
        onRetry: () {
          setState(() => _sessions = null);
          _fetchUsername();
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    Widget loading() => SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: SkeletonLoader(label: context.tr('menu_logged_devices')),
    );
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: AppBar(title: Text(context.tr('menu_logged_devices'))),
      body: SafeArea(
        top: false,
        child: _loadFailed
            ? _error()
            : _sessions == null || _currentDeviceId.isEmpty
            ? loading()
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _sessions,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return _error();
                  if (!snapshot.hasData) return loading();
                  final docs = snapshot.requireData.docs;
                  if (docs.isEmpty)
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: EmptyState(
                          title: context.tr('msg_no_other_devices'),
                          icon: LucideIcons.smartphone,
                        ),
                      ),
                    );
                  final trusted = docs.any(
                    (doc) =>
                        doc.id == _currentDeviceId &&
                        doc.data()['isTrusted'] == true,
                  );
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                    itemCount: docs.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      final name =
                          data['deviceName'] as String? ??
                          context.tr('unknown_device');
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: SessionDeviceCard(
                            key: ValueKey(doc.id),
                            data: data,
                            isCurrentDevice: doc.id == _currentDeviceId,
                            isCurrentDeviceTrusted: trusted,
                            requested: _isTrustRequested,
                            onRevoke: () => _revokeSession(doc.id, name),
                            onRequestTrust: () => _requestTrust(name),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

/// The card owns no session state. The screen still performs reauthentication.
class SessionDeviceCard extends StatelessWidget {
  const SessionDeviceCard({
    super.key,
    required this.data,
    required this.isCurrentDevice,
    required this.isCurrentDeviceTrusted,
    required this.requested,
    required this.onRevoke,
    required this.onRequestTrust,
  });
  final Map<String, dynamic> data;
  final bool isCurrentDevice, isCurrentDeviceTrusted, requested;
  final VoidCallback onRevoke, onRequestTrust;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final bool isActive = data['isActive'] ?? false;
    final bool isTrusted = data['isTrusted'] ?? false;
    final String deviceName =
        data['deviceName'] ?? context.tr('unknown_device');
    final String os = data['os'] ?? context.l10n.uiUnknown;
    final String location = data['location'] ?? context.l10n.uiUnknown;

    final Timestamp? lastLoginTs = data['lastLogin'];
    final Timestamp? lastAccessTs = data['lastAccess'];

    String lastLoginStr = context.l10n.uiUnknown;
    if (lastLoginTs != null) {
      lastLoginStr = DateFormat(
        'HH:mm dd/MM/yyyy',
      ).format(lastLoginTs.toDate());
    }

    String lastAccessStr = context.l10n.uiUnknown;
    if (lastAccessTs != null) {
      lastAccessStr = DateFormat(
        'HH:mm dd/MM/yyyy',
      ).format(lastAccessTs.toDate());
    }

    // Checking if > 30 days
    bool isExpired = false;
    if (lastAccessTs != null) {
      if (DateTime.now().difference(lastAccessTs.toDate()).inDays > 30) {
        isExpired = true;
      }
    }

    final bool effectivelyActive = isActive && !isExpired;
    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: c.textMuted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: type.bodySmall!.copyWith(
                color: c.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
    final desktop = RegExp(
      'mac|windows|linux',
      caseSensitive: false,
    ).hasMatch(os);
    return ZenSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(11),
                  child: Icon(
                    desktop ? LucideIcons.monitor : LucideIcons.smartphone,
                    color: c.accentOnSoft,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deviceName, style: type.titleMedium),
                    Text(
                      os,
                      style: type.bodySmall!.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: context.tr(
                  effectivelyActive ? 'status_logged_in' : 'status_logged_out',
                ),
                tone: effectivelyActive ? c.lan : c.offline,
                dot: true,
              ),
              if (isCurrentDevice)
                StatusBadge(
                  label: context.tr('this_device'),
                  tone: ZenTone(c.accentOnSoft, c.accentSoft),
                ),
              if (isTrusted)
                StatusBadge(
                  label: context.l10n.uiSessionTrusted,
                  tone: c.lan,
                  icon: LucideIcons.shieldCheck,
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Divider(height: 1),
          ),
          line(LucideIcons.mapPin, location),
          line(
            LucideIcons.logInDir,
            '${context.tr('last_login')} · $lastLoginStr',
          ),
          line(
            LucideIcons.clock,
            '${context.tr('last_access')} · $lastAccessStr',
          ),
          if (effectivelyActive &&
              !isCurrentDevice &&
              isCurrentDeviceTrusted) ...[
            const SizedBox(height: 16),
            DestructiveButton(
              tonal: true,
              icon: LucideIcons.logOut,
              label: context.tr('btn_logout'),
              onPressed: onRevoke,
            ),
          ],
          if (effectivelyActive && isCurrentDevice && !isTrusted) ...[
            const SizedBox(height: 16),
            PrimaryButton(
              label: context.tr(
                requested ? 'btn_request_sent' : 'btn_request_trust',
              ),
              icon: requested ? LucideIcons.check : LucideIcons.shieldCheck,
              onPressed: requested ? null : onRequestTrust,
            ),
          ],
        ],
      ),
    );
  }
}
