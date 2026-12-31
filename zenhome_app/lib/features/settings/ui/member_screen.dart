import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:zenhome_app/features/settings/logic/member_directory.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/features/home/ui/main_layout.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/premium_dialog.dart';
import 'package:zenhome_app/core/widgets/user_avatar.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/settings/logic/member_controller.dart';

class MemberScreen extends ConsumerStatefulWidget {
  const MemberScreen({super.key});

  @override
  ConsumerState<MemberScreen> createState() => _MemberScreenState();
}

class _MemberScreenState extends ConsumerState<MemberScreen> {
  final TextEditingController _usernameController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  String? _inviteError;
  Future<void> _sendInvite(String currentUsername) async {
    if (ref.read(memberControllerProvider)) return;
    setState(() => _inviteError = null);
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final bool isEspLinked =
        activeConfig.macAddress.isNotEmpty &&
        activeConfig.macAddress != 'unknown_mac' &&
        activeConfig.macAddress != 'unknown';

    if (!isEspLinked) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('err_esp_required_for_invite'),
        isError: true,
      );
      return;
    }

    String targetUsername = _usernameController.text.trim();
    if (targetUsername.isEmpty) {
      setState(() => _inviteError = context.tr('err_invalid_username'));
      return;
    }
    if (targetUsername == currentUsername) {
      setState(() => _inviteError = context.tr('err_self_invite'));
      return;
    }

    final result = await ref
        .read(memberControllerProvider.notifier)
        .sendInvite(targetUsername);
    if (!mounted) return;

    if (result.success) {
      _usernameController.clear();
      showFloatingToast(
        context,
        context.tr('toast_success'),
        '${context.tr('msg_send_success')} $targetUsername',
      );
    } else {
      final msg = result.errorMessage == 'err_user_not_found'
          ? context.tr('err_user_not_found')
          : (result.errorMessage ?? context.tr('error'));
      setState(() => _inviteError = msg);
    }
  }

  void _acceptInvite(String ownerUsername) async {
    showFloatingToast(
      context,
      context.tr('msg_processing'),
      '${context.tr('msg_syncing_home')} $ownerUsername...',
    );
    final result = await ref
        .read(memberControllerProvider.notifier)
        .acceptInvite(ownerUsername);
    if (!mounted) return;

    if (result.success) {
      showFloatingToast(
        context,
        context.tr('toast_success'),
        context.tr('msg_sync_success'),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const MainLayout()),
        (Route<dynamic> route) => false,
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  void _rejectInvite(String ownerUsername) async {
    final result = await ref
        .read(memberControllerProvider.notifier)
        .rejectInvite(ownerUsername);
    if (!mounted) return;

    if (result.success) {
      showFloatingToast(
        context,
        context.tr('toast_success'),
        '${context.tr('msg_reject_success')} $ownerUsername',
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  void _removeMember(String memberUsername) async {
    final result = await ref
        .read(memberControllerProvider.notifier)
        .removeMember(memberUsername);
    if (!mounted) return;

    if (result.success) {
      showFloatingToast(
        context,
        context.tr('msg_deleted_title'),
        '${context.tr('msg_revoke_success')} $memberUsername',
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  void _toggleDisableMember(String memberUsername, bool isDisabled) async {
    final result = await ref
        .read(memberControllerProvider.notifier)
        .toggleDisableMember(memberUsername, isDisabled);
    if (!mounted) return;

    if (result.success) {
      showFloatingToast(
        context,
        context.tr('toast_success'),
        isDisabled
            ? context.l10n.msg_disabled_member(memberUsername)
            : context.l10n.msg_enabled_member(memberUsername),
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  void _toggleAutomationEditor(String memberUsername, bool canEdit) async {
    final result = await ref
        .read(memberControllerProvider.notifier)
        .toggleAutomationEditor(memberUsername, canEdit);
    if (!mounted) return;

    if (result.success) {
      showFloatingToast(
        context,
        context.tr('toast_success'),
        canEdit
            ? '${context.tr('msg_grant_edit')} $memberUsername'
            : '${context.tr('msg_revoke_edit')} $memberUsername',
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  void _changeRole(String memberUsername, String newRole) async {
    final result = await ref
        .read(memberControllerProvider.notifier)
        .changeRole(memberUsername, newRole);
    if (!mounted) return;

    if (result.success) {
      showFloatingToast(
        context,
        context.tr('toast_success'),
        context.l10n.msg_role_granted(
          newRole == 'co_owner'
              ? context.tr('co_owner')
              : context.tr('member_role'),
          memberUsername,
        ),
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  void _confirmRemoveMember(String memberUsername) {
    showPremiumConfirmDialog(
      context: context,
      title: context.tr('confirm_title'),
      message: context
          .tr('msg_confirm_revoke')
          .replaceAll('{email}', memberUsername),
      confirmText: context.tr('btn_revoke'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
      icon: LucideIcons.userRoundMinus,
      onConfirm: () {
        _removeMember(memberUsername);
      },
    );
  }

  void _cancelSentInvite(String targetUsername) async {
    final result = await ref
        .read(memberControllerProvider.notifier)
        .cancelSentInvite(targetUsername);
    if (!mounted) return;

    if (result.success) {
      showFloatingToast(
        context,
        context.tr('toast_success'),
        context.l10n.uiRevokeInvite(targetUsername),
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  void _showDevicePermissionsDialog(
    String memberUsername,
    List<dynamic>? currentAllowedList,
  ) {
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final allDevices = activeConfig.devices;

    // Nếu currentAllowedList == null, nghĩa là toàn quyền (all allowed)
    bool isCustom = currentAllowedList != null;
    final Set<String> selectedIds = currentAllowedList != null
        ? currentAllowedList.map((e) => e.toString()).toSet()
        : allDevices.map((e) => e.id).toSet();
    AppSheet.show<void>(
      context,
      (_) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final l = dialogCtx.l10n;
          final type = Theme.of(context).textTheme;
          return AppSheet(
            title: context.tr('device_permissions_title'),
            subtitle: memberUsername,
            icon: LucideIcons.shieldCheck,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    context.tr('member_all_devices'),
                    style: type.titleSmall,
                  ),
                  value: !isCustom,
                  onChanged: (value) => setDialogState(() {
                    isCustom = !value;
                    if (!isCustom) {
                      selectedIds.clear();
                      selectedIds.addAll(allDevices.map((d) => d.id));
                    }
                  }),
                ),
                if (isCustom) ...[
                  Text(
                    l.member_select_devices_count(
                      '${selectedIds.length}',
                      '${allDevices.length}',
                    ),
                    style: type.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  if (allDevices.isEmpty)
                    EmptyState(
                      title: context.tr('no_device'),
                      icon: LucideIcons.plug,
                    ),
                  for (final dev in allDevices)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(dev.name),
                      subtitle: Text(
                        context.tr(dev.room),
                        style: type.bodySmall,
                      ),
                      value: selectedIds.contains(dev.id),
                      onChanged: (value) => setDialogState(() {
                        if (value == true) {
                          selectedIds.add(dev.id);
                        } else {
                          selectedIds.remove(dev.id);
                        }
                      }),
                    ),
                ],
                const SizedBox(height: 12),
                PrimaryButton(
                  label: context.tr('btn_save_changes'),
                  icon: LucideIcons.check,
                  onPressed: () async {
                    if (!mounted || ref.read(memberControllerProvider)) return;
                    final current = ref.read(homeConfigProvider).activeConfig;
                    Navigator.pop(dialogCtx);
                    if (current.role != 'owner' ||
                        current.userId != activeConfig.userId)
                      return;
                    final toSave = isCustom ? selectedIds.toList() : null;
                    final res = await ref
                        .read(memberControllerProvider.notifier)
                        .updateDevicePermissions(memberUsername, toSave);
                    if (!mounted) return;
                    if (res.success) {
                      showFloatingToast(
                        context,
                        context.tr('toast_success'),
                        res.message ?? l.uiMemberSave,
                      );
                    } else {
                      showFloatingToast(
                        context,
                        context.tr('error'),
                        res.errorMessage ?? l.uiSaveError,
                        isError: true,
                      );
                    }
                  },
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: Text(context.tr('btn_cancel')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showMemberActions(
    String email,
    bool coOwner,
    bool editAutomation,
    List<dynamic>? allowed,
  ) {
    final homeId = ref.read(homeConfigProvider).activeConfig.userId;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    AppSheet.show<void>(context, (ctx) {
      void choose(VoidCallback callback) {
        Navigator.pop(ctx);
        if (!mounted || ref.read(memberControllerProvider)) return;
        final live = ref.read(homeConfigProvider).activeConfig;
        if (live.userId == homeId && live.role == 'owner') callback();
      }

      return AppSheet(
        title: l.uiReviewRole,
        subtitle: email,
        icon: LucideIcons.userRoundCog,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final role in ['member', 'co_owner']) ...[
              ZenSurface(
                padding: const EdgeInsets.all(12),
                radius: 16,
                color: (role == 'co_owner') == coOwner
                    ? ctx.zenTokens.accentSoft
                    : ctx.zenTokens.subtle,
                onTap: () => choose(() {
                  if ((role == 'co_owner') != coOwner) _changeRole(email, role);
                }),
                child: Row(
                  children: [
                    Icon(
                      (role == 'co_owner') == coOwner
                          ? LucideIcons.circleCheck
                          : LucideIcons.circle,
                      size: 20,
                      color: ctx.zenTokens.accentPrimary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctx.tr(
                              role == 'member'
                                  ? 'member_role'
                                  : 'role_co_owner_full',
                            ),
                            style: type.titleSmall,
                          ),
                          Text(
                            ctx.tr(
                              role == 'member'
                                  ? 'role_member_desc'
                                  : 'role_co_owner_desc',
                            ),
                            style: type.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (!coOwner)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l.uiAutoEditor, style: type.titleSmall),
                value: editAutomation,
                onChanged: (v) =>
                    choose(() => _toggleAutomationEditor(email, v)),
              ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: ctx.tr('device_permissions_title'),
              icon: LucideIcons.slidersHorizontal,
              onPressed: () =>
                  choose(() => _showDevicePermissionsDialog(email, allowed)),
            ),
            const SizedBox(height: 10),
            DestructiveButton(
              label: ctx.tr('btn_kick'),
              icon: LucideIcons.userRoundMinus,
              tonal: true,
              onPressed: () => choose(() => _confirmRemoveMember(email)),
            ),
          ],
        ),
      );
    });
  }

  Widget _invite(String username, bool linked, bool busy) {
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    return ZenSurface(
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow =
              box.maxWidth < MediaQuery.textScalerOf(context).scale(302);
          final input = TextField(
            controller: _usernameController,
            enabled: linked && !busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (text) {
              if (_inviteError != null) setState(() => _inviteError = null);
            },
            onSubmitted: (!linked || busy)
                ? null
                : (_) => _sendInvite(username),
            decoration: InputDecoration(
              hintText: l.username_member,
              hintStyle: type.bodySmall,
              hintMaxLines: 2,
              errorText: _inviteError,
              errorMaxLines: 4,
              prefixIcon: narrow
                  ? null
                  : const Icon(LucideIcons.userRound, size: 18),
            ),
          );
          final button = PrimaryButton(
            label: context.tr('btn_add'),
            icon: LucideIcons.plus,
            isLoading: busy,
            expand: narrow,
            compact: !narrow,
            onPressed: linked && !busy ? () => _sendInvite(username) : null,
          );
          if (narrow)
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [input, const SizedBox(height: 8), button],
            );
          return Row(
            children: [
              Expanded(child: input),
              const SizedBox(width: 10),
              button,
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    final bool isLoading = ref.watch(memberControllerProvider);
    final activeConfig = ref.watch(homeConfigProvider).activeConfig;
    final selected = (
      id: activeConfig.userId,
      owner: activeConfig.role == 'owner',
    );
    final directoryProvider = memberDirectoryProvider(selected);
    final bool isEspLinked =
        activeConfig.macAddress.isNotEmpty &&
        activeConfig.macAddress != 'unknown_mac' &&
        activeConfig.macAddress != 'unknown';
    final stream = ref.watch(directoryProvider);
    final top = Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BackButton(),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    context.tr('family_members'),
                    style: type.titleLarge,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.uiMemberHome(activeConfig.homeName),
                  style: type.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: RefreshIndicator(
          color: c.accentPrimary,
          onRefresh: () async {
            try {
              ref.invalidate(directoryProvider);
              await ref.read(directoryProvider.future);
            } catch (_) {
              // The provider renders its error and retry action.
            }
          },
          child: CustomScrollView(
            key: PageStorageKey('members-${activeConfig.userId}'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: top),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                sliver: stream.when(
                  loading: () => SliverToBoxAdapter(
                    child: SkeletonLoader(label: l.uiMemberLoad),
                  ),
                  error: (err, stack) => SliverToBoxAdapter(
                    child: ErrorState(
                      title: l.uiRosterError,
                      message: l.member_load_error,
                      retryLabel: context.tr('btn_retry'),
                      onRetry: () => ref.invalidate(directoryProvider),
                    ),
                  ),
                  data: (directory) {
                    final data = directory.home;
                    final invites = directory.invitations
                        .map((v) => v.toString())
                        .toList();
                    List<String> list(String key) =>
                        (data[key] as List?)?.whereType<String>().toList() ??
                        const [];
                    final sent = list('sentInvitations');
                    final shared = list('sharedWith');
                    final disabled = list('disabledMembers').toSet();
                    final editors = list('automationEditors').toSet();
                    final count =
                        shared.where((s) => !disabled.contains(s)).length + 1;
                    final owner = directory.owner;
                    final roles = (data['memberRoles'] as Map?) ?? const {};
                    final permissions =
                        (data['memberDevicePermissions'] as Map?) ?? const {};
                    Widget section(
                      String title, {
                      String? count,
                      String? note,
                    }) => Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: SectionHeader(
                        title: title,
                        count: count,
                        action: note == null
                            ? null
                            : Text(note, style: type.bodySmall),
                      ),
                    );
                    return SliverList.list(
                      children: [
                        if (invites.isNotEmpty) ...[
                          section(
                            context.tr('new_invite'),
                            count: '${invites.length}',
                          ),
                          for (final inviter in invites)
                            ZenSurface(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(inviter, style: type.titleSmall),
                                  Text(
                                    context.tr('invite_desc'),
                                    style: type.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      PrimaryButton(
                                        label: l.uiAcceptInvite,
                                        icon: LucideIcons.check,
                                        expand: false,
                                        compact: true,
                                        onPressed: isLoading
                                            ? null
                                            : () => _acceptInvite(inviter),
                                      ),
                                      OutlinedButton(
                                        onPressed: isLoading
                                            ? null
                                            : () => _rejectInvite(inviter),
                                        child: Text(l.uiDeclineInvite),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ] else if (!owner)
                          EmptyState(
                            title: l.uiNoInvitations,
                            icon: LucideIcons.mail,
                          ),
                        if (owner) ...[
                          if (!isEspLinked)
                            OfflineBanner(
                              unlinked: true,
                              title: context.tr(
                                'esp_required_for_invite_title',
                              ),
                              message: context.tr(
                                'err_esp_required_for_invite',
                              ),
                              label: context.tr('btn_link_hub_now'),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const WifiSetupScreen(),
                                ),
                              ),
                            ),
                          if (sent.isNotEmpty) ...[
                            section(l.uiPendingPeople, count: '${sent.length}'),
                            for (final target in sent)
                              ZenSurface(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(target, style: type.titleSmall),
                                          Text(
                                            context.tr(
                                              'invite_pending_confirm',
                                            ),
                                            style: type.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: context.tr('btn_revoke'),
                                      icon: Icon(
                                        LucideIcons.x,
                                        color: c.danger.ink,
                                      ),
                                      onPressed: isLoading
                                          ? null
                                          : () => _cancelSentInvite(target),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          if (isEspLinked) ...[
                            section(l.add_new_member),
                            _invite(directory.username, isEspLinked, isLoading),
                          ],
                          section(
                            l.linked_list,
                            count: '${shared.length + 1}',
                            note: l.uiMemberCount('$count'),
                          ),
                          ZenSurface(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                MemberRow(
                                  name: directory.username,
                                  role: context.tr('owner_role'),
                                  isSelf: true,
                                  disabled: false,
                                ),
                                for (final email in shared) ...[
                                  Divider(
                                    height: 1,
                                    indent: 60,
                                    color: c.borderSubtle,
                                  ),
                                  MemberRow(
                                    name: email,
                                    role: context.tr(
                                      roles[email] == 'co_owner'
                                          ? 'co_owner'
                                          : 'member_role',
                                    ),
                                    disabled: disabled.contains(email),
                                    custom: permissions[email] != null,
                                    onChanged: isLoading
                                        ? null
                                        : (v) =>
                                              _toggleDisableMember(email, !v),
                                    onDetails: isLoading
                                        ? null
                                        : () => _showMemberActions(
                                            email,
                                            roles[email] == 'co_owner',
                                            editors.contains(email),
                                            permissions[email] as List?,
                                          ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (shared.isEmpty)
                            EmptyState(
                              title: context.tr('empty_member'),
                              icon: LucideIcons.users,
                              message: isEspLinked ? l.uiMemberListHint : null,
                            )
                          else
                            ZenSurface(
                              color: c.accentSoft,
                              radius: 16,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    LucideIcons.info,
                                    color: c.accentOnSoft,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      l.uiMemberPermissions,
                                      style: type.bodySmall!.copyWith(
                                        color: c.accentOnSoft,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MemberRow extends StatelessWidget {
  const MemberRow({
    super.key,
    required this.name,
    required this.role,
    required this.disabled,
    this.isSelf = false,
    this.custom = false,
    this.onDetails,
    this.onChanged,
  });
  final String name, role;
  final bool disabled, isSelf, custom;
  final VoidCallback? onDetails;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final tone = disabled
        ? c.offline
        : isSelf
        ? c.plug
        : c.cloud;
    final address = name.trim();
    final identity = address.split('@').first;
    final detail = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              address,
              style: type.titleSmall!.copyWith(
                color: disabled ? c.textMuted : c.textPrimary,
              ),
            ),
            StatusBadge(label: role, tone: tone),
            if (disabled)
              StatusBadge(
                label: context.tr('member_disabled'),
                tone: c.offline,
                icon: LucideIcons.pause,
              ),
            if (custom)
              StatusBadge(
                label: context.tr('member_selected_devices_only'),
                tone: c.warning,
                icon: LucideIcons.slidersHorizontal,
              ),
          ],
        ),
      ],
    );
    final trailing = isSelf
        ? Text(context.l10n.uiOwnerYou, style: type.bodySmall)
        : Semantics(
            label: '${context.tr('member_active')} · $address',
            child: Switch.adaptive(value: !disabled, onChanged: onChanged),
          );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onDetails,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: LayoutBuilder(
            builder: (context, box) {
              final narrow =
                  box.maxWidth < MediaQuery.textScalerOf(context).scale(305);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: tone.fill,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                UserAvatar.initials(identity),
                                style: type.labelLarge!.copyWith(
                                  color: tone.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: detail),
                      if (!narrow) ...[const SizedBox(width: 6), trailing],
                    ],
                  ),
                  if (narrow)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: trailing,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
