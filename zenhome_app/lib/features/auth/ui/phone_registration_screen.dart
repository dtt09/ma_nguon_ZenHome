import 'package:flutter/material.dart';
import 'package:zenhome_app/features/auth/ui/register_screen.dart';

/// Start on the phone tab of the registration form.
class PhoneRegistrationScreen extends StatelessWidget {
  const PhoneRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RegisterScreen(initialTab: 1);
  }
}
