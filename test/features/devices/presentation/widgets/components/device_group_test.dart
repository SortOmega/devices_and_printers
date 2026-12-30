import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:devices_and_printers/features/devices/presentation/widgets/components/device_card.dart';
import 'package:devices_and_printers/features/devices/presentation/widgets/components/device_group.dart';
import 'package:devices_and_printers/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('builds only visible device cards', (tester) async {
    final devices = List.generate(
      60,
      (index) => Device(
        id: 'usb:$index',
        name: 'Device $index',
        type: DeviceType.keyboard,
        connection: DeviceConnection.usb,
        status: DeviceStatus.active,
      ),
    );
    final deviceNotifiers = {
      for (final device in devices) device.id: ValueNotifier(device),
    };

    await tester.pumpWidget(
      _testApp(devices: devices, deviceNotifiers: deviceNotifiers),
    );

    expect(find.byType(DeviceCard), findsWidgets);
    expect(find.byType(DeviceCard).evaluate().length, lessThan(devices.length));

    await tester.pumpWidget(const SizedBox.shrink());
    for (final notifier in deviceNotifiers.values) {
      notifier.dispose();
    }
  });

  testWidgets('updates a card when its device value changes', (tester) async {
    const activeDevice = Device(
      id: 'usb:keyboard',
      name: 'Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
    );
    final deviceNotifier = ValueNotifier(activeDevice);
    final deviceNotifiers = {activeDevice.id: deviceNotifier};

    await tester.pumpWidget(
      _testApp(devices: const [activeDevice], deviceNotifiers: deviceNotifiers),
    );

    deviceNotifier.value = const Device(
      id: 'usb:keyboard',
      name: 'Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.disconnected,
    );
    await tester.pump();

    expect(
      tester.widget<DeviceCard>(find.byType(DeviceCard)).device.status,
      DeviceStatus.disconnected,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    deviceNotifier.dispose();
  });
}

Widget _testApp({
  required List<Device> devices,
  required Map<String, ValueListenable<Device>> deviceNotifiers,
}) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: CustomScrollView(
        slivers: [
          DeviceGroup(
            title: 'Devices',
            devices: devices,
            selectedDeviceIds: const {},
            onDeviceSelected: (_) {},
            deviceListenable: (deviceId) => deviceNotifiers[deviceId]!,
          ),
        ],
      ),
    ),
  );
}
