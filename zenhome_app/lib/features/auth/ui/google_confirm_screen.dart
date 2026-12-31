import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

class GoogleConfirmScreen extends ConsumerWidget {
  final String email;

  const GoogleConfirmScreen({super.key, required this.email});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ZenFormPage(
      title: l.account_not_registered,
      back: false,
      actions: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: BackButton(onPressed: () => Navigator.pop(context, false)),
        ),
      ],
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.zenTokens.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.zenTokens.borderSubtle),
        ),
        child: Image.asset('public/google_logo.png', height: 30, width: 30),
      ),
      body: ZenSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.ask_register_google(email),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: l.btn_create_account,
              icon: LucideIcons.userRoundPlus,
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context, true);
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context, false);
              },
              child: Text(l.btn_cancel),
            ),
          ],
        ),
      ),
    );
  }
}
