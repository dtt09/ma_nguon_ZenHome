import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'package:zenhome_app/features/auth/logic/auth_provider.dart';

typedef MemberHome = ({String id, bool owner});

class MemberDirectory {
  final String username;
  final bool owner;
  final List<dynamic> invitations;
  final Map<String, dynamic> home;
  const MemberDirectory(this.username, this.owner, this.invitations, this.home);
}

Future<MemberDirectory> _fromServer(String homeId) async {
  final data = await HomeAccessService.memberDirectory(homeId);
  return MemberDirectory(
    data['username'] as String,
    data['owner'] == true,
    List.of(data['pendingInvitations'] as List),
    Map<String, dynamic>.from(data['roster'] as Map),
  );
}

Future<MemberDirectory> _load(MemberHome selected, String uid) async {
  try {
    return await _fromServer(selected.id);
  } on MemberDirectoryAccessException {
    rethrow;
  } catch (_) {
    // Existing backends may not expose the roster route yet. Firestore rules
    // independently authorize each document read.
    const server = GetOptions(source: Source.server);
    final profile = await HomeAccessService.findPrimary(uid, options: server);
    if (profile == null || profile.data()['uid'] != uid) {
      throw StateError('profile-unavailable');
    }
    final owner = selected.owner;
    final home = !owner
        ? <String, dynamic>{}
        : selected.id == profile.id
        ? profile.data()
        : (await FirebaseFirestore.instance
                  .collection('users')
                  .doc(selected.id)
                  .get(server))
              .data();
    if (home == null || (owner && home['uid'] != uid))
      throw StateError('home-unavailable');
    return MemberDirectory(
      profile.id,
      owner,
      List.of(profile.data()['pendingInvitations'] as List? ?? []),
      home,
    );
  }
}

final memberDirectoryProvider = StreamProvider.autoDispose
    .family<MemberDirectory, MemberHome>((ref, selected) {
      ref.watch(authStateProvider.select((auth) => auth.valueOrNull?.uid));
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return Stream.error(StateError('signed-out'));
      final updates = StreamController<MemberDirectory>();
      final subscriptions = <StreamSubscription<dynamic>>[];
      var disposed = false;
      ref.onDispose(() {
        disposed = true;
        for (final s in subscriptions) {
          unawaited(s.cancel());
        }
        unawaited(updates.close());
      });
      Future<void> start() async {
        try {
          var directory = await _load(
            selected,
            user.uid,
          ).timeout(const Duration(seconds: 20));
          if (disposed) return;
          if (FirebaseAuth.instance.currentUser?.uid != user.uid)
            throw StateError('session-changed');
          updates.add(directory);
          var accessLost = false;
          Future<void>? accessCheck;
          Future<void> verifyAccess() async {
            try {
              final current = await _fromServer(selected.id);
              if (!disposed &&
                  FirebaseAuth.instance.currentUser?.uid == user.uid &&
                  !accessLost) {
                directory = current;
                updates.add(current);
              }
            } catch (error, stack) {
              accessLost = true;
              if (!disposed) updates.addError(error, stack);
            }
          }

          final docs = FirebaseFirestore.instance.collection('users');
          final ids = {directory.username, if (directory.owner) selected.id};
          for (final id in ids) {
            subscriptions.add(
              docs
                  .doc(id)
                  .snapshots()
                  .listen(
                    (snapshot) {
                      if (disposed ||
                          accessLost ||
                          snapshot.metadata.isFromCache)
                        return;
                      final data = snapshot.data();
                      if (data == null ||
                          data['uid'] != user.uid ||
                          FirebaseAuth.instance.currentUser?.uid != user.uid) {
                        accessLost = true;
                        updates.addError(StateError('access-changed'));
                        return;
                      }
                      directory = MemberDirectory(
                        directory.username,
                        directory.owner,
                        id == directory.username
                            ? List.of(data['pendingInvitations'] as List? ?? [])
                            : directory.invitations,
                        id == selected.id && directory.owner
                            ? data
                            : directory.home,
                      );
                      updates.add(directory);
                    },
                    onError: (Object e) {
                      if (!disposed &&
                          e is FirebaseException &&
                          e.code == 'permission-denied') {
                        accessCheck ??= verifyAccess().whenComplete(
                          () => accessCheck = null,
                        );
                      }
                    },
                  ),
            );
          }
        } catch (e, stack) {
          if (!disposed) updates.addError(e, stack);
        }
      }

      unawaited(start());
      return updates.stream;
    });
