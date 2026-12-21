import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

/// The native call may return before its first callback. Bound the wait for
/// that callback, while still accepting auto-verification after codeSent.
Future<void> startPhoneVerification({
  required String phoneNumber,
  required void Function(PhoneAuthCredential) verificationCompleted,
  required void Function(Object) verificationFailed,
  required void Function(String, int?) codeSent,
}) async {
  bool expired = false;
  final firstResult = Completer<void>();
  void received() {
    if (!firstResult.isCompleted) firstResult.complete();
  }

  unawaited(
    FirebaseAuth.instance
        .verifyPhoneNumber(
          phoneNumber: phoneNumber,
          verificationCompleted: (credential) {
            if (expired) return;
            received();
            verificationCompleted(credential);
          },
          verificationFailed: (error) {
            if (expired) return;
            expired = true;
            received();
            verificationFailed(error);
          },
          codeSent: (id, token) {
            if (expired) return;
            received();
            codeSent(id, token);
          },
          codeAutoRetrievalTimeout: (_) {},
        )
        .catchError((Object error) {
          if (expired) return;
          expired = true;
          received();
          verificationFailed(error);
        }),
  );
  await firstResult.future.timeout(
    const Duration(seconds: 35),
    onTimeout: () {
      expired = true;
      verificationFailed(
        TimeoutException('SMS verification request timed out'),
      );
    },
  );
}
