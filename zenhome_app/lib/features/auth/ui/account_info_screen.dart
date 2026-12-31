import 'package:flutter/material.dart';
import 'package:zenhome_app/features/auth/ui/profile_screen.dart';

/// Keep existing routes pointing to the shared profile form.
class AccountInfoScreen extends StatelessWidget {
  const AccountInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProfileScreen();
  }
}
