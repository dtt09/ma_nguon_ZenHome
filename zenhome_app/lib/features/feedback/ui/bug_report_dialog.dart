import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/helpers.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

Future<void> showBugReportDialog(BuildContext context) =>
    BugReportDialog.show(context);

class BugReportDialog extends StatefulWidget {
  const BugReportDialog({super.key});

  static Future<void> show(BuildContext context) {
    return AppSheet.show<void>(context, (_) => const BugReportDialog());
  }

  @override
  State<BugReportDialog> createState() => _BugReportDialogState();
}

class _BugReportDialogState extends State<BugReportDialog> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _selectedCategory = 'ui';
  bool _isSubmitting = false;

  static const List<Map<String, dynamic>> _categories = [
    {
      'id': 'ui',
      'labelKey': 'bug_report_category_ui',
      'icon': LucideIcons.palette,
    },
    {
      'id': 'mqtt',
      'labelKey': 'bug_report_category_network',
      'icon': LucideIcons.wifi,
    },
    {
      'id': 'device',
      'labelKey': 'bug_report_category_control',
      'icon': LucideIcons.toggleRight,
    },
    {
      'id': 'automation',
      'labelKey': 'bug_report_category_scene',
      'icon': LucideIcons.sparkles,
    },
    {
      'id': 'other',
      'labelKey': 'bug_report_category_other',
      'icon': LucideIcons.circleQuestionMark,
    },
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  final _form = GlobalKey<FormState>();
  Future<void> _submitReport() async {
    if (_isSubmitting || !_form.currentState!.validate()) return;
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();

    final defaultDeviceModel = context.tr('bug_report_device_mobile');
    final defaultAuthorName = context.tr('bug_report_user_zenhome');
    final successTitle = context.tr('toast_success');
    final successMsg = context.tr('bug_report_success_msg');
    final errTitle = context.tr('error');
    final errPrefix = context.l10n.uiReportError;

    setState(() => _isSubmitting = true);
    HapticFeedback.lightImpact();

    try {
      final user = FirebaseAuth.instance.currentUser;
      String deviceModel = defaultDeviceModel;
      try {
        final deviceInfo = DeviceInfoPlugin();
        if (Platform.isAndroid) {
          final androidInfo = await deviceInfo.androidInfo;
          deviceModel =
              '${androidInfo.brand} ${androidInfo.model} (Android ${androidInfo.version.release})';
        } else if (Platform.isIOS) {
          final iosInfo = await deviceInfo.iosInfo;
          deviceModel =
              '${iosInfo.utsname.machine} (iOS ${iosInfo.systemVersion})';
        }
      } catch (_) {}

      String appVersion = '1.8.21';
      int buildNumber = 209;
      try {
        final pkg = await PackageInfo.fromPlatform();
        appVersion = pkg.version;
        buildNumber = int.tryParse(pkg.buildNumber) ?? 209;
      } catch (_) {}

      final contact = getDisplayEmailOrPhone(user);

      final reportData = {
        'userId': user?.uid ?? 'guest',
        'authorName':
            user?.displayName ??
            (contact.isNotEmpty ? contact : defaultAuthorName),
        'contactInfo': contact,
        'category': _selectedCategory,
        'title': title,
        'description': desc,
        'deviceModel': deviceModel,
        'appVersion': appVersion,
        'buildNumber': buildNumber,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('bug_reports')
          .add(reportData);

      if (user != null && user.uid.isNotEmpty) {
        try {
          final primary = await HomeAccessService.findPrimary(user.uid);
          if (primary != null) {
            await primary.reference.collection('bug_reports').add(reportData);
          }
        } catch (_) {}
      }

      if (!mounted) return;
      Navigator.pop(context);
      showFloatingToast(context, successTitle, successMsg);
    } catch (e) {
      if (!mounted) return;
      showFloatingToast(context, errTitle, errPrefix, isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    return AppSheet(
      title: l.bug_report_modal_title,
      subtitle: l.bug_report_modal_subtitle,
      icon: LucideIcons.messageSquare,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.bug_report_category_label, style: type.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final cat in _categories)
                  ChoiceChip(
                    avatar: Icon(
                      cat['icon'] as IconData,
                      size: 16,
                      color: cat['id'] == _selectedCategory
                          ? c.accentOnSoft
                          : c.textMuted,
                    ),
                    label: Text(context.tr(cat['labelKey'] as String)),
                    selected: cat['id'] == _selectedCategory,
                    showCheckmark: false,
                    onSelected: _isSubmitting
                        ? null
                        : (_) {
                            HapticFeedback.selectionClick();
                            setState(
                              () => _selectedCategory = cat['id'] as String,
                            );
                          },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              enabled: !_isSubmitting,
              controller: _titleController,
              textInputAction: TextInputAction.next,
              validator: (v) => (v?.trim().isEmpty ?? true)
                  ? l.bug_report_err_empty_title
                  : null,
              decoration: InputDecoration(
                labelText: l.bug_report_title_label,
                hintText: l.bug_report_title_hint,
                errorMaxLines: 4,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              enabled: !_isSubmitting,
              controller: _descController,
              minLines: 4,
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              keyboardType: TextInputType.multiline,
              validator: (v) => (v?.trim().isEmpty ?? true)
                  ? l.bug_report_err_empty_desc
                  : null,
              decoration: InputDecoration(
                labelText: l.bug_report_desc_label,
                alignLabelWithHint: true,
                hintText: l.bug_report_desc_hint,
                hintMaxLines: 5,
                errorMaxLines: 4,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.info, size: 18, color: c.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.bug_report_auto_attach_hint,
                    style: type.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: l.bug_report_btn_submit,
              icon: LucideIcons.send,
              isLoading: _isSubmitting,
              onPressed: _submitReport,
            ),
          ],
        ),
      ),
    );
  }
}
