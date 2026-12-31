import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/user_avatar.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/admin/ui/admin_login_screen.dart';
import 'package:zenhome_app/features/admin/ui/device_mapping_screen.dart';
import 'package:zenhome_app/features/settings/ui/appearance_preferences.dart';
import 'support/home_lab.dart';

void main() {
  prepareHomeTests();
  test('Avatar initials use whole graphemes and the first and last name', () {
    expect(UserAvatar.initials('  Nguyễn Văn Minh  '), 'NM');
    expect(UserAvatar.initials('lan.anh'), 'LA');
    expect(UserAvatar.initials('Đỗ'), 'Đ');
    expect(UserAvatar.initials(''), '?');
  });
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets(
      'Six uncut presets keep their persisted identities at ${scale}x',
      (t) async {
        final lab = HomeLab();
        final selected = <AppThemePreset>[];
        await lab.show(
          t,
          SingleChildScrollView(
            child: AppearancePreferences(
              mode: ThemeMode.system,
              language: 'vi',
              preset: AppThemePreset.emeraldZen,
              onThemeChanged: (_, _) {},
              onLanguageChanged: (_) {},
              onPresetChanged: selected.add,
            ),
          ),
          size: Size(scale > 1 ? 320 : 360, 640),
          scale: scale,
          dark: scale == 1.5,
        );
        for (final p in ThemePresetConfig.presets) {
          final cell = find.byKey(ValueKey('preset-${p.preset.name}'));
          await t.ensureVisible(cell);
          await t.pumpAndSettle();
          final name = find.descendant(
            of: cell,
            matching: find.text(p.titleVi),
          );
          expect(name, findsOneWidget);
          expect(t.widget<Text>(name).maxLines, isNull);
          expect(t.getSize(cell).height, greaterThanOrEqualTo(48));
          await t.tap(cell);
          await t.pumpAndSettle();
        }
        expect(
          selected,
          ThemePresetConfig.presets.skip(1).map((p) => p.preset),
        );
        expect(find.text('Titanium'), findsOneWidget);
        await lab.close(t);
      },
    );
  }

  testWidgets(
    'An incorrect administrator password cannot expose the relay list',
    (t) async {
      final lab = HomeLab();
      lab.home.activeConfig.adminPass = 'only-a-test';
      await lab.show(
        t,
        const AdminLoginScreen(),
        size: const Size(360, 640),
        scale: 1.5,
      );
      expect(find.byType(AdminWarningBanner), findsOneWidget);
      final pass = find.byKey(const ValueKey('admin-password'));
      await t.ensureVisible(pass);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(pass).obscureText, isTrue);
      await t.enterText(pass, 'different');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(find.textContaining('Mật khẩu chưa đúng'), findsOneWidget);
      expect(find.byType(DeviceMappingScreen), findsNothing);
      expect(lab.mqtt.published, isEmpty);
      await lab.close(t);
    },
  );

  testWidgets(
    'Mapping list builds lazily. Cancel and confirm delete affect only the draft',
    (t) async {
      final lab = HomeLab();
      final cfg = lab.home.activeConfig;
      for (int i = 0; i < 70; i++) {
        cfg.devices.add(
          DeviceConfig(
            id: 'test-$i',
            room: 'room_1',
            name: 'Thiết bị $i',
            icon: 'power',
            pin: i + 50,
          ),
        );
      }
      await lab.show(
        t,
        const DeviceMappingScreen(),
        size: const Size(360, 760),
      );
      expect(find.byType(AdminWarningBanner), findsOneWidget);
      expect(find.text('Thiết bị 69'), findsNothing);
      final remove = find.byKey(const ValueKey('remove-light'));
      await t.ensureVisible(remove);
      await t.pumpAndSettle();
      await t.tap(remove);
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('confirm-remove-relay')),
        findsOneWidget,
      );
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Đèn bàn'), findsOneWidget);
      await t.tap(remove);
      await t.pumpAndSettle();
      final confirm = find.byKey(const ValueKey('confirm-remove-relay'));
      await t.ensureVisible(confirm);
      await t.pumpAndSettle();
      await t.tap(confirm);
      await t.pumpAndSettle();
      expect(find.text('Đèn bàn'), findsNothing);
      expect(find.text('Chưa lưu'), findsOneWidget);
      expect(cfg.devices, hasLength(72));
      expect(lab.mqtt.published, isEmpty);
      await lab.close(t);
    },
  );
  testWidgets('Duplicate GPIO is rejected before a relay can be added', (
    t,
  ) async {
    final lab = HomeLab();
    await lab.show(t, const DeviceMappingScreen(), size: const Size(360, 720));
    await t.tap(find.byKey(const ValueKey('add-relay')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('relay-name')),
      'Đèn hành lang',
    );
    final apply = find.byKey(const ValueKey('apply-relay'));
    await t.ensureVisible(apply);
    await t.pumpAndSettle();
    await t.tap(apply);
    await t.pumpAndSettle();
    expect(find.text('Xung đột chân GPIO'), findsWidgets);
    expect(lab.home.activeConfig.devices, hasLength(2));
    expect(lab.mqtt.published, isEmpty);
    await lab.close(t);
  });
  testWidgets(
    'Unsaved mapping explicitly offers keep editing or discard, neither saves',
    (t) async {
      final lab = HomeLab();
      await lab.show(
        t,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const DeviceMappingScreen(),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
        size: const Size(360, 760),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('remove-light')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('confirm-remove-relay')));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Bỏ thay đổi chưa lưu?'), findsOneWidget);
      await t.tap(find.text('Tiếp tục chỉnh sửa'));
      await t.pumpAndSettle();
      expect(find.byType(DeviceMappingScreen), findsOneWidget);
      expect(find.text('Chưa lưu'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(find.text('Bỏ thay đổi'));
      await t.pumpAndSettle();
      expect(find.byType(DeviceMappingScreen), findsNothing);
      expect(lab.home.activeConfig.devices, hasLength(2));
      expect(lab.mqtt.published, isEmpty);
      await lab.close(t);
    },
  );
}
