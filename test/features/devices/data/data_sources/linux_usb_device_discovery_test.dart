import 'dart:io';

import 'package:devices_and_printers/features/devices/data/data_sources/linux_usb_device_discovery.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/linux_usb_port_discovery.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory usbDevicesDirectory;

  setUp(() async {
    usbDevicesDirectory = await Directory.systemTemp.createTemp('usb-test-');
  });

  tearDown(() async {
    await usbDevicesDirectory.delete(recursive: true);
  });

  test('uses the sysfs port path for discovered USB devices', () async {
    final deviceDirectory = Directory('${usbDevicesDirectory.path}/1-2.3');
    await deviceDirectory.create();
    await File('${deviceDirectory.path}/busnum').writeAsString('1\n');
    await File('${deviceDirectory.path}/devnum').writeAsString('4\n');
    await File('${deviceDirectory.path}/idVendor').writeAsString('1234\n');
    await File('${deviceDirectory.path}/idProduct').writeAsString('5678\n');
    await File('${deviceDirectory.path}/manufacturer')
        .writeAsString('Example\n');
    await File('${deviceDirectory.path}/product').writeAsString('Keyboard\n');
    await File('${deviceDirectory.path}/serial').writeAsString('KEYBOARD-01\n');
    final discovery = LinuxUsbDeviceDiscovery(
      portDiscovery: LinuxUsbPortDiscovery(
        devicesDirectory: usbDevicesDirectory,
      ),
    );

    final devices = await discovery.discover(
      'Bus 001 Device 004: ID 1234:5678 Example Keyboard\n',
      printers: [],
    );

    expect(devices, hasLength(1));
    expect(devices.single.type, DeviceType.keyboard);
    expect(devices.single.connectionPort, '1-2.3');
    expect(devices.single.additionalDetails['usbPortPath'], '1-2.3');
    expect(devices.single.id, 'usb:1234:5678:KEYBOARD-01');
    expect(devices.single.vendor, 'Example');
    expect(devices.single.additionalDetails['usbProduct'], 'Keyboard');
  });

  test('keeps the lsusb location when sysfs has no device mapping', () async {
    final discovery = LinuxUsbDeviceDiscovery(
      portDiscovery: LinuxUsbPortDiscovery(
        devicesDirectory: usbDevicesDirectory,
      ),
    );

    final devices = await discovery.discover(
      'Bus 001 Device 004: ID 1234:5678 Example Keyboard\n',
      printers: [],
    );

    expect(devices.single.connectionPort, 'Bus 001 Device 004');
    expect(devices.single.additionalDetails['usbPortPath'], isNull);
    expect(devices.single.additionalDetails['usbVendorId'], '1234');
    expect(devices.single.additionalDetails['usbProductId'], '5678');
  });
}
