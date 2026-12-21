import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_messaging/firebase_messaging.dart';



import 'package:zenhome_app/core/models/smart_config.dart';

import 'package:zenhome_app/features/home/logic/home_config_provider.dart';

import 'package:zenhome_app/core/providers/mqtt_provider.dart';

import 'package:zenhome_app/core/utils/localization_extension.dart';

import 'package:zenhome_app/core/utils/helpers.dart';

import 'package:zenhome_app/features/home/ui/main_layout.dart';

import 'package:flutter/foundation.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';


import 'package:zenhome_app/core/services/ble_local_service.dart';
import 'package:zenhome_app/core/providers/local_network_provider.dart';



mixin HomeSyncMixin on ConsumerState<MainLayout> {

  StreamSubscription<DocumentSnapshot>? userDocSubscription;

  StreamSubscription<DocumentSnapshot>? ownerUpdateSubscription;

  Timer? _reconnectDebounceTimer;

  String? cachedUsername;

  int _subscriptionGeneration = 0;
  Timer? _sharedRefreshTimer;



  void initHomeSync() {

    listenForHomeUpdates();

  }



  bool _areDevicesEqual(List<DeviceConfig> a, List<DeviceConfig> b) {

    if (a.length != b.length) return false;

    for (int i = 0; i < a.length; i++) {

      if (a[i].id != b[i].id ||

          a[i].name != b[i].name ||

          a[i].pin != b[i].pin ||

          a[i].room != b[i].room ||

          a[i].icon != b[i].icon) {

        return false;

      }

    }

    return true;

  }



  void listenForHomeUpdates() async {

    final generation = ++_subscriptionGeneration;
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final targetDocId = activeConfig.userId;
    try {
      cachedUsername ??= (await HomeAccessService.findPrimary(currentUser.uid))?.id;
    } catch (error) {
      debugPrint('Lỗi tải tài khoản chính: $error');
    }
    if (!mounted || generation != _subscriptionGeneration || cachedUsername == null) return;

    // 1. Lắng nghe cập nhật của chính tài khoản người dùng

    if (cachedUsername != null && cachedUsername!.isNotEmpty) {

      userDocSubscription?.cancel();

      userDocSubscription = FirebaseFirestore.instance.collection('users').doc(cachedUsername).snapshots().listen((docSnapshot) async {

        if (!mounted || generation != _subscriptionGeneration || !docSnapshot.exists) return;

        final data = docSnapshot.data() as Map<String, dynamic>;



        // Nếu người dùng đang ở nhà của chính mình (owner), đồng bộ ngay thiết bị & MAC

        final currentActive = ref.read(homeConfigProvider).activeConfig;

        if (currentActive.userId == cachedUsername) {

          _processDocUpdate(data, currentActive);

        }



        final sharedIds = {
          if (data['ownerUsername'] is String && data['ownerUsername'] != '') data['ownerUsername'] as String,
          if (data['sharedHomeIds'] is List) ...(data['sharedHomeIds'] as List).whereType<String>(),
        };
        final known = ref.read(homeConfigProvider).availableHomes.where((h) => h.role != 'owner').map((h) => h.userId).toSet();
        if (!setEquals(known, sharedIds)) {
          await ref.read(homeConfigProvider).syncFromFirestore();
        }
      }, onError: (err) {

        debugPrint("Lỗi stream user doc: $err");

      });

    }



    if (targetDocId.isEmpty || targetDocId == 'guest' || targetDocId == cachedUsername) return;
    if (activeConfig.role != 'owner') {
      bool loading = false;
      Future<void> refresh() async {
        if (loading) return;
        loading = true;
        try {
          final updated = await HomeAccessService.sharedConfig(targetDocId);
          if (!mounted || generation != _subscriptionGeneration) return;
          final provider = ref.read(homeConfigProvider);
          if (provider.activeConfig.userId != targetDocId) return;
          if (updated == null) {
            _handleKickedFromHome();
          } else if (jsonEncode(provider.activeConfig.toJson()) != jsonEncode(updated.toJson())) {
            await provider.saveConfigToStorage(updated);
          }
        } catch (error) {
          debugPrint('Lỗi tải quyền thành viên: $error');
        } finally {
          loading = false;
        }
      }

      _sharedRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
      await refresh();
      return;
    }

    ownerUpdateSubscription = FirebaseFirestore.instance.collection('users').doc(targetDocId).snapshots().listen((snapshot) {
      if (!mounted || generation != _subscriptionGeneration) return;
      final current = ref.read(homeConfigProvider).activeConfig;
      final data = snapshot.data();
      if (data != null && current.userId == targetDocId) _processDocUpdate(data, current);
    }, onError: (Object error) => debugPrint('Lỗi tải nhà: $error'));
  }

  void _processDocUpdate(Map<String, dynamic> data, SmartConfig activeConfig) async {

    bool needReconnect = false;

    final name = data['homeName'] ?? data['displayName'] ?? activeConfig.homeName;
    final icon = data['homeIcon'] ?? activeConfig.homeIcon;
    final type = data['homeType'] ?? activeConfig.homeType;
    final color = data['homeColor'] ?? activeConfig.homeColor;
    final rules = data['homeRules'] is List ? (data['homeRules'] as List).whereType<String>().toList() : activeConfig.homeRules;
    bool configChanged = name != activeConfig.homeName || icon != activeConfig.homeIcon ||
        type != activeConfig.homeType || color != activeConfig.homeColor || !listEquals(rules, activeConfig.homeRules);
    if (configChanged) {
      activeConfig.homeName = name;
      activeConfig.homeIcon = icon;
      activeConfig.homeType = type;
      activeConfig.homeColor = color;
      activeConfig.homeRules = rules;
    }
    // Đồng bộ danh sách thiết bị

    if (data.containsKey('devices') && data['devices'] != null) {

      List<DeviceConfig> restoredDevices = (data['devices'] as List)

          .map((e) => DeviceConfig.fromJson(e))

          .toList();

      if (!_areDevicesEqual(activeConfig.devices, restoredDevices)) {

        activeConfig.devices = restoredDevices;

        needReconnect = true;

        configChanged = true;

      }

    } else if (activeConfig.devices.isNotEmpty) {

      activeConfig.devices = [];

      needReconnect = true;

      configChanged = true;

    }



    // Đồng bộ MAC Address

    if (data.containsKey('macAddress')) {

      if (activeConfig.macAddress != data['macAddress']) {

        final rawMac = data['macAddress']?.toString() ?? '';
        activeConfig.macAddress = (rawMac == 'unknown_mac' || rawMac == 'unknown') ? '' : rawMac;

        needReconnect = true;

        configChanged = true;

      }

    }



    // Đồng bộ MQTT Server

    if (data.containsKey('mqttServer') && activeConfig.mqttServer != data['mqttServer']) {

      activeConfig.mqttServer = data['mqttServer'];

      needReconnect = true;

      configChanged = true;

    }



    if (configChanged) {

      await ref.read(homeConfigProvider).saveConfigToStorage(activeConfig);

      if (!mounted || ref.read(homeConfigProvider).activeConfig.userId != activeConfig.userId) return;

      // Đồng bộ phân quyền và cấu hình mới nhất cho mạng cục bộ & BLE

      ref.read(localNetworkServiceProvider).startMonitoring(

        targetMac: activeConfig.macAddress,

        adminPass: activeConfig.adminPass,

        userId: activeConfig.userId,

        role: activeConfig.role,

        isDisabled: activeConfig.isDisabled,

        allowedDevices: activeConfig.allowedDevices,

      );

      if (mounted) setState(() {});

    }



    if (needReconnect) {

      _reconnectDebounceTimer?.cancel();

      _reconnectDebounceTimer = Timer(const Duration(milliseconds: 600), () {

        if (!mounted || ref.read(homeConfigProvider).activeConfig.userId != activeConfig.userId) return;

        ref.read(mqttRepositoryProvider).disconnect();

        ref.read(mqttRepositoryProvider).connect(

          userId: activeConfig.userId,

          mqttServer: activeConfig.mqttServer,

          mqttPrefix: activeConfig.mqttPrefix,

          dynamicTopics: getDynamicDeviceTopicsList(activeConfig),

          mqttUser: activeConfig.mqttUser,

          mqttPass: activeConfig.mqttPass,

        );

      });

    }

  }



  void _handleKickedFromHome() async {

    _sharedRefreshTimer?.cancel();
    ownerUpdateSubscription?.cancel();

    final currentConfig = ref.read(homeConfigProvider).activeConfig;

    

    ref.read(mqttRepositoryProvider).disconnect();
    ref.read(localNetworkServiceProvider).stopMonitoring();
    BleLocalService().stop();
    final provider = ref.read(homeConfigProvider);
    await provider.setAvailableHomes(provider.availableHomes.where((h) => h.userId != currentConfig.userId).toList());
    try {

      await FirebaseMessaging.instance.unsubscribeFromTopic('home_${currentConfig.userId}');

      await FirebaseMessaging.instance.unsubscribeFromTopic('home_${currentConfig.userId}_vi');

      await FirebaseMessaging.instance.unsubscribeFromTopic('home_${currentConfig.userId}_en');

    } catch (e) {

      debugPrint('Error unsubscribing from topic: $e');

    }

    

    if (mounted) {

      showDialog(

        context: context,

        barrierDismissible: false,

        builder: (ctx) => AlertDialog(

          title: Text(context.tr('error'), style: const TextStyle(fontWeight: FontWeight.bold)),

          content: Text(context.tr('msg_kicked_desc')),

          actions: [

            ElevatedButton(

              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F766E), foregroundColor: Colors.white),

              onPressed: () {

                Navigator.pop(ctx);

                Navigator.of(context).pushReplacement(

                  MaterialPageRoute(builder: (context) => const MainLayout()),

                );

              },

              child: Text(context.tr('btn_agree')),

            )

          ],

        ),

      );

    }

  }



  void disposeHomeSync() {
    _subscriptionGeneration++;
    _sharedRefreshTimer?.cancel();

    _reconnectDebounceTimer?.cancel();

    userDocSubscription?.cancel();

    ownerUpdateSubscription?.cancel();

  }

}



