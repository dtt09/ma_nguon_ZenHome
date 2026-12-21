import 'dart:async';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zenhome_app/core/models/smart_config.dart';

final homeConfigProvider = ChangeNotifierProvider<HomeConfigNotifier>((ref) {
  return HomeConfigNotifier();
});

class HomeConfigNotifier extends ChangeNotifier {
  SmartConfig _activeConfig = SmartConfig(
    userId: 'guest',
    macAddress: '',
    devices: [],
  );
  List<SmartConfig> _availableHomes = [];
  int _syncGeneration = 0;
  int _switchGeneration = 0;
  
  final _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  SmartConfig get activeConfig => _activeConfig;
  List<SmartConfig> get availableHomes => _availableHomes;

  Future<void> loadConfigFromStorage() async {
    String? homesJson = await _secureStorage.read(key: 'available_homes');
    String? activeId = await _secureStorage.read(key: 'active_home_id');
    
    // Migration fallback from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    if (homesJson == null) {
      homesJson = prefs.getString('available_homes');
      if (homesJson != null) {
        await _secureStorage.write(key: 'available_homes', value: homesJson);
        await prefs.remove('available_homes');
      }
    }
    
    if (activeId == null) {
      activeId = prefs.getString('active_home_id');
      if (activeId != null) {
        await _secureStorage.write(key: 'active_home_id', value: activeId);
        await prefs.remove('active_home_id');
      }
    }

    if (homesJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(homesJson);
        _availableHomes = decoded.map((e) => SmartConfig.fromJson(e)).toList();
      } catch (e) {
        _availableHomes = [];
      }
    }

    if (activeId != null && _availableHomes.isNotEmpty) {
      try {
        _activeConfig = _availableHomes.firstWhere((h) => h.userId == activeId);
      } catch (e) {
        _activeConfig = _availableHomes.first;
      }
    } else if (_availableHomes.isNotEmpty) {
      _activeConfig = _availableHomes.first;
    }
    notifyListeners();
  }

  Future<void> saveConfigToStorage(SmartConfig newConfig) async {
    _activeConfig = newConfig;
    
    int index = _availableHomes.indexWhere((h) => h.userId == newConfig.userId);
    if (index != -1) {
      _availableHomes[index] = newConfig;
    } else {
      _availableHomes.add(newConfig);
    }

    await _secureStorage.write(key: 'active_home_id', value: _activeConfig.userId);
    await _secureStorage.write(key: 'available_homes', value: jsonEncode(_availableHomes.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> switchActiveHome(String userId) async {
    final request = ++_switchGeneration;
    final home = _availableHomes.where((h) => h.userId == userId).firstOrNull;
    if (home == null) throw StateError('Không tìm thấy nhà.');
    if (home.role != 'owner') {
      final refreshed = await HomeAccessService.sharedConfig(userId);
      if (request != _switchGeneration) return;
      if (refreshed == null || !_availableHomes.any((h) => h.userId == userId)) {
        await setAvailableHomes(_availableHomes.where((h) => h.userId != userId).toList());
        throw StateError('Quyền truy cập nhà đã bị thu hồi hoặc tạm khóa.');
      }
      await saveConfigToStorage(refreshed);
    } else {
      _activeConfig = home;
      try {
        await _secureStorage.write(key: 'active_home_id', value: userId).timeout(const Duration(seconds: 2));
      } catch (e) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('active_home_id', userId);
      }
      notifyListeners();
    }
  }

  Future<void> setAvailableHomes(List<SmartConfig> homes) async {
    _availableHomes = homes;
    if (_availableHomes.isNotEmpty) {
      _activeConfig = homes.firstWhere((home) => home.userId == _activeConfig.userId, orElse: () => homes.first);
    } else {
      _activeConfig = SmartConfig(userId: 'guest', macAddress: '', devices: []);
    }
    
    await _secureStorage.write(key: 'active_home_id', value: _activeConfig.userId);
    await _secureStorage.write(key: 'available_homes', value: jsonEncode(_availableHomes.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> clearAllHomes() async {
    _syncGeneration++;
    _switchGeneration++;
    _availableHomes = [];
    _activeConfig = SmartConfig(
      userId: 'guest',
      macAddress: '',
      devices: [],
    );
    await _secureStorage.delete(key: 'active_home_id');
    await _secureStorage.delete(key: 'available_homes');
    notifyListeners();
  }

  /// Tạo ngôi nhà mới do chính tài khoản này làm chủ
  Future<SmartConfig?> createNewHome({
    required String homeName,
    required String homeId,
    String homeIcon = 'home',
    String homeType = 'townhouse',
    String homeColor = '#0F766E',
    List<String> homeRules = const [],
  }) async {
    try {
      final trimmedName = homeName.trim();
      if (trimmedName.isEmpty) return null;

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return null;

      final primary = await HomeAccessService.findPrimary(currentUser.uid);
      if (primary == null) return null;
      final primaryUsername = primary.id;
      await HomeAccessService.post(primaryUsername, 'create-subhome', {
        'homeId': homeId,
        'homeName': trimmedName,
        'homeIcon': homeIcon,
        'homeType': homeType,
        'homeColor': homeColor,
        'homeRules': homeRules,
      });
      if (FirebaseAuth.instance.currentUser?.uid != currentUser.uid) return null;

      final newHomeConfig = SmartConfig(
        userId: homeId,
        macAddress: '',
        mqttServer: 'e164fa85145b4a4c8e56a723ef3187e1.s1.eu.hivemq.cloud',
        devices: [],
        role: 'owner',
        homeName: trimmedName,
        ownerEmail: primaryUsername,
        canEditAutomation: true,
        isSubHome: true,
        homeIcon: homeIcon,
        homeType: homeType,
        homeColor: homeColor,
        homeRules: homeRules,
      );

      await saveConfigToStorage(newHomeConfig);
      return newHomeConfig;
    } catch (e) {
      debugPrint("Lỗi tạo nhà mới: $e");
      rethrow;
    }
  }

  /// Cập nhật thuộc tính, biểu tượng, màu sắc và bộ quy tắc ngôi nhà
  Future<bool> updateHomeProperties({
    required String homeId,
    String? homeName,
    String? homeIcon,
    String? homeType,
    String? homeColor,
    List<String>? homeRules,
  }) async {
    try {
      final idx = _availableHomes.indexWhere((h) => h.userId == homeId);
      if (idx == -1 || _availableHomes[idx].role != 'owner') return false;

      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (homeName != null && homeName.trim().isNotEmpty) {
        updateData['homeName'] = homeName.trim();
        updateData['displayName'] = homeName.trim();
      }
      if (homeIcon != null) updateData['homeIcon'] = homeIcon;
      if (homeType != null) updateData['homeType'] = homeType;
      if (homeColor != null) updateData['homeColor'] = homeColor;
      if (homeRules != null) updateData['homeRules'] = homeRules;

      await FirebaseFirestore.instance.collection('users').doc(homeId).update(updateData);
      final home = _availableHomes.where((h) => h.userId == homeId && h.role == 'owner').firstOrNull;
      if (home == null) return false;
      if (homeName != null && homeName.trim().isNotEmpty) home.homeName = homeName.trim();
      if (homeIcon != null) home.homeIcon = homeIcon;
      if (homeType != null) home.homeType = homeType;
      if (homeColor != null) home.homeColor = homeColor;
      if (homeRules != null) home.homeRules = List.of(homeRules);
      if (_activeConfig.userId == homeId) _activeConfig = home;

      await _secureStorage.write(
        key: 'available_homes',
        value: jsonEncode(_availableHomes.map((e) => e.toJson()).toList()),
      );
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint("Lỗi cập nhật thuộc tính nhà: $e");
      return false;
    }
  }

  /// Đổi tên một ngôi nhà
  Future<bool> renameHome(String homeId, String newName) async {
    if (newName.trim().isEmpty) return false;
    return updateHomeProperties(homeId: homeId, homeName: newName);
  }

  /// Xóa một ngôi nhà phụ do mình làm chủ (Không cho phép xóa nhà chính mặc định)
  Future<bool> deleteHome(String homeId) async {
    try {
      final home = _availableHomes.where((h) => h.userId == homeId).firstOrNull;
      if (home == null || !home.isSubHome || home.role != 'owner') return false;
      await HomeAccessService.post(homeId, 'delete-subhome', {});
      await setAvailableHomes(_availableHomes.where((h) => h.userId != homeId).toList());
      return true;
    } catch (e) {
      debugPrint("Lỗi xóa nhà: $e");
      return false;
    }
  }

  Future<({Map<String, dynamic>? data, bool allowStored})> _readPrivateCredentials(
    DocumentReference<Map<String, dynamic>> privateRef,
  ) async {
        try {
          final snapshot = await privateRef.get().timeout(const Duration(seconds: 5));
          return (data: snapshot.data(), allowStored: snapshot.metadata.isFromCache);
        } on TimeoutException {
          try {
            final snapshot = await privateRef.get(const GetOptions(source: Source.cache)).timeout(const Duration(seconds: 1));
            return (data: snapshot.data(), allowStored: true);
          } catch (_) {
            return (data: null, allowStored: true);
          }
        } on FirebaseException catch (error) {
          if (error.code == 'permission-denied') {
            // The user can open an owned home even when the private document is restricted.
            return (data: null, allowStored: false);
          }
          if (error.code != 'unavailable') rethrow;
          return (data: null, allowStored: true);
        }
  }

  Future<bool> restoreSessionHomes(User user, SessionHomes session) async {
    final generation = ++_syncGeneration;
    final users = FirebaseFirestore.instance.collection('users');
    await Future.wait(session.homes.where((home) => home.role == 'owner').map((home) async {
      final record = await _readPrivateCredentials(users.doc(home.userId).collection('private').doc('credentials'));
      final stored = record.allowStored ? _availableHomes.where((h) =>
          h.userId == home.userId && h.role == 'owner' && h.ownerEmail == session.username).firstOrNull : null;
      home.adminPass = record.data?['adminPass'] as String? ?? stored?.adminPass ?? '';
      home.mqttPass = record.data?['mqttPass'] as String? ?? stored?.mqttPass;
    }));
    if (generation != _syncGeneration || FirebaseAuth.instance.currentUser?.uid != user.uid) return false;
    await setAvailableHomes(session.homes);
    return true;
  }

  /// Đồng bộ trực tiếp 100% dữ liệu tài khoản, thiết bị và tất cả các nhà từ Cloud Firestore
  Future<bool> syncFromFirestore({
    String? targetUsername,
    QuerySnapshot<Map<String, dynamic>>? ownedDocuments,
  }) async {
    final generation = ++_syncGeneration;
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return false;

      // 1. Tìm tất cả các nhà mà tài khoản này sở hữu (uid == currentUser.uid)
      final ownDocsQuery = ownedDocuments ?? await FirebaseFirestore.instance.collection('users')
          .where('uid', isEqualTo: currentUser.uid)
          .get().timeout(const Duration(seconds: 12));

      if (ownDocsQuery.docs.isEmpty || ownDocsQuery.docs.any((doc) => doc.data()['uid'] != currentUser.uid)) return false;

      // Xác định username của nhà chính (doc có isSubHome != true)
      final primaryDoc = HomeAccessService.primaryProfile(ownDocsQuery.docs);
      if (primaryDoc == null) return false;
      final primaryUsername = primaryDoc.id;
      if (targetUsername != null && targetUsername != primaryUsername) return false;

      // Older accounts may still need an identity record. Its remote write
      // acknowledgement is independent of restoring the verified home snapshot.
      unawaited(FirebaseFirestore.instance.collection('membership_identities').doc(currentUser.uid)
          .set({'username': primaryUsername}).catchError((Object error) {
            debugPrint('Membership identity sync deferred: ${error.runtimeType}');
          }));
      List<SmartConfig> updatedHomes = [];
      final privateDocs = await Future.wait(ownDocsQuery.docs.map((doc) =>
          _readPrivateCredentials(doc.reference.collection('private').doc('credentials'))));

      // Nạp tất cả các nhà sở hữu (cả nhà chính và các nhà phụ)
      for (final (index, doc) in ownDocsQuery.docs.indexed) {
        final data = doc.data();
        final homeId = doc.id;
        final private = privateDocs[index];
        final credentials = private.data;
        final stored = private.allowStored
            ? _availableHomes.where((home) => home.role == 'owner' && home.userId == homeId).firstOrNull
            : null;
        final bool isSub = (data['isSubHome'] == true) || (homeId != primaryUsername);

        List<DeviceConfig> restoredDevices = [];
        if (data['devices'] != null) {
          restoredDevices = (data['devices'] as List).map((e) => DeviceConfig.fromJson(e)).toList();
        }

        String fallbackName = isSub ? 'Nhà phụ' : 'Nhà chính của tôi';
        String homeName = data['homeName'] ?? data['displayName'] ?? fallbackName;

        final rawHomeMac = data['macAddress']?.toString() ?? '';
        final cleanHomeMac = (rawHomeMac == 'unknown_mac' || rawHomeMac == 'unknown') ? '' : rawHomeMac;

        updatedHomes.add(SmartConfig(
          userId: homeId,
          macAddress: cleanHomeMac,
          mqttServer: (data['mqttServer'] != null && data['mqttServer'].toString().isNotEmpty && data['mqttServer'] != 'broker.emqx.io')
              ? data['mqttServer']
              : 'e164fa85145b4a4c8e56a723ef3187e1.s1.eu.hivemq.cloud',
          mqttUser: data['mqttUser'],
          mqttPass: credentials?['mqttPass'] ?? stored?.mqttPass,
          adminPass: credentials?['adminPass'] ?? stored?.adminPass ?? '',
          devices: restoredDevices,
          role: 'owner',
          homeName: homeName,
          ownerEmail: primaryUsername,
          canEditAutomation: true,
          isSubHome: isSub,
          homeIcon: data['homeIcon'] ?? 'home',
          homeType: data['homeType'] ?? 'townhouse',
          homeColor: data['homeColor'] ?? '#0F766E',
          homeRules: data['homeRules'] != null ? List<String>.from(data['homeRules']) : [],
        ));
      }

      // 2. Tìm các nhà được chia sẻ (Shared Homes):
      // A. Qua trường ownerUsername trên document chính
      final primaryData = primaryDoc.data();

      List<String> sharedOwnerUsernames = [];
      if (primaryData['ownerUsername'] != null && primaryData['ownerUsername'].toString().isNotEmpty) {
        sharedOwnerUsernames.add(primaryData['ownerUsername'].toString());
      }

      final ids = primaryData['sharedHomeIds'];
      if (ids is List) sharedOwnerUsernames.addAll(ids.whereType<String>());

      // Tải thông tin từng nhà được chia sẻ
      final ownedIds = updatedHomes.map((home) => home.userId).toSet();
      final sharedHomes = await Future.wait(sharedOwnerUsernames.toSet().difference(ownedIds).map((ownerUsername) async {
        try {
          return await HomeAccessService.sharedConfig(ownerUsername).timeout(const Duration(seconds: 10));
        } catch (e) {
          debugPrint("Lỗi tải nhà chia sẻ $ownerUsername: $e");
          return null;
        }
      }));
      updatedHomes.addAll(sharedHomes.whereType<SmartConfig>());

      if (generation != _syncGeneration || FirebaseAuth.instance.currentUser?.uid != currentUser.uid) return false;
      await setAvailableHomes(updatedHomes);
      return true;
    } catch (e) {
      debugPrint("Lỗi syncFromFirestore: $e");
      return false;
    }
  }

  /// Gọi hàm này sau khi bạn đã thay đổi trực tiếp (mutate) thuộc tính của activeConfig (ví dụ: đổi tên thiết bị)
  void notifyChanges() {
    notifyListeners();
  }
}
