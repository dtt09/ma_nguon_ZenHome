// Debug-only entry point for a disposable Android emulator.
// Supply a signed, newer ZenHome APK in the private cache via adb run-as.
// No network, account or production release configuration is required.
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';

Future<void> main() async {
  if (!kDebugMode || !Platform.isAndroid) return;
  WidgetsFlutterBinding.ensureInitialized();
  final cache = await getTemporaryDirectory();
  final marker = File('${cache.path}/probe.txt');
  final status = ValueNotifier('Waiting for test APK');
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ValueListenableBuilder(
            valueListenable: status,
            builder: (_, value, _) => Text(value),
          ),
        ),
      ),
    ),
  );
  if (!await marker.exists()) return;
  final args = (await marker.readAsString()).trim().split(' ');
  await marker.delete();
  final path = '${cache.path}/zenhome_update_probe.apk';
  status.value = 'Testing build ${args.first}';
  final result = await AppUpdateService.installApkFile(
    path,
    expectedBuild: int.parse(args.first),
    expectedHash: args.last,
  );
  status.value = result;
  debugPrint('ZENHOME_PROBE_RESULT=$result');
}
