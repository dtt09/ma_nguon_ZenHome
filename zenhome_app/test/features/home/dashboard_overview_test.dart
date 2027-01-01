import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/features/home/ui/components/adaptive_home_header.dart';

Widget _screen({
  bool alert = false,
  double scale = 1,
  bool oneRoom = false,
}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DashboardOverview(
                    greeting: const SizedBox(height: 48, child: Text('Hello')),
                    weather: const _Readings(),
                    notices: [
                      if (alert)
                        const SizedBox(height: 74, child: Text('Lock')),
                    ],
                    rooms: oneRoom
                        ? null
                        : const SizedBox(height: 48, child: Text('Rooms')),
                    section: const SizedBox(height: 48, child: Text('Devices')),
                  ),
                  const SizedBox(height: 110, child: Text('Lamp')),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

class _Readings extends StatefulWidget {
  const _Readings();
  @override
  State<_Readings> createState() => _ReadingsState();
}

class _ReadingsState extends State<_Readings> {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 56, child: Text('Temperature'));
}

void main() {
  testWidgets(
    'landscape fits two rows inside the system insets and keeps weather state',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 760);
      addTearDown(t.view.reset);
      await t.pumpWidget(_screen());
      final initial = t.state(find.byType(_Readings));
      double y(String value) => t.getCenter(find.byKey(ValueKey(value))).dy;
      expect(y('greeting'), lessThan(y('weather')));
      expect(y('rooms'), lessThan(y('section')));
      t.view.physicalSize = const Size(760, 360);
      t.view.padding = const FakeViewPadding(top: 24, right: 48);
      await t.pumpAndSettle();
      expect(y('greeting'), closeTo(y('weather'), .5));
      expect(y('rooms'), closeTo(y('section'), .5));
      expect(
        t.getRect(find.byKey(const ValueKey('weather'))).right,
        closeTo(760 - 48 - 20, .5),
      );
      expect(t.getTopLeft(find.text('Lamp')).dy, lessThan(146));
      expect(t.state(find.byType(_Readings)), same(initial));
      await t.pumpWidget(_screen(alert: true));
      final banner = t.getRect(find.byKey(const ValueKey('notice-0')));
      expect(banner.width, closeTo(760 - 48 - 40, .5));
      expect(banner.top, greaterThan(y('weather')));
      expect(banner.bottom, lessThan(y('rooms')));
      expect(t.state(find.byType(_Readings)), same(initial));
      t.view.padding = const FakeViewPadding();
      t.view.physicalSize = const Size(360, 760);
      await t.pumpAndSettle();
      expect(y('notice-0'), lessThan(y('weather')));
      expect(t.state(find.byType(_Readings)), same(initial));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'large text stacks both rows and a single room leaves the section full width',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(720, 360);
      addTearDown(t.view.reset);
      await t.pumpWidget(_screen(scale: 2));
      double y(String value) => t.getCenter(find.byKey(ValueKey(value))).dy;
      expect(y('greeting'), lessThan(y('weather')));
      expect(y('rooms'), lessThan(y('section')));
      await t.pumpWidget(_screen(oneRoom: true));
      expect(find.byKey(const ValueKey('rooms')), findsNothing);
      expect(t.getSize(find.byKey(const ValueKey('section'))).width, 680);
      expect(t.takeException(), isNull);
    },
  );
}
