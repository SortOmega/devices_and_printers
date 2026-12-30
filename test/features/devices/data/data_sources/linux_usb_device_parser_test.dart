import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/linux_usb_device_parser.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';

void main() {
  const parser = LinuxUsbDeviceParser();

  test('classifies integrated cameras and preserves USB port paths', () {
    final devices = parser.parse(
      'Bus 001 Device 008: ID 0bda:58f4 Integrated_Webcam_HD\n'
      'Bus 001 Device 009: ID 046d:0825 Logitech C920 Webcam\n',
      const [],
      const {'1:8': '1-3.2'},
    );

    expect(devices, hasLength(2));
    final integratedCamera = devices.first;
    expect(integratedCamera.type, DeviceType.camera);
    expect(integratedCamera.connection, DeviceConnection.integrated);
    expect(integratedCamera.connectionPort, '1-3.2');
    expect(integratedCamera.additionalDetails['usbPortPath'], '1-3.2');
    expect(integratedCamera.details, contains('Bus 001 Device 008'));

    final externalCamera = devices.last;
    expect(externalCamera.type, DeviceType.camera);
    expect(externalCamera.connection, DeviceConnection.usb);
    expect(externalCamera.connectionPort, 'Bus 001 Device 009');
  });

  test('filters USB infrastructure and configured printer duplicates', () {
    const configuredPrinter = Device(
      id: 'printer:PLOTTER-GCC-AR24',
      name: 'PLOTTER-GCC-AR24',
      type: DeviceType.plotter,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
      details: 'usb://GCC/AR-24?serial=0.0',
    );
    final devices = parser.parse(
      'Bus 001 Device 002: ID 1234:5678 Example Keyboard\n'
      'Bus 001 Device 003: ID 2345:6789 Generic USB Hub\n'
      'Bus 001 Device 004: ID 8087:0026 Corp. AX201 Bluetooth\n'
      'Bus 003 Device 005: ID 0f0b:801a GCC AR-24\n',
      const [configuredPrinter],
      const {},
    );

    expect(devices, hasLength(1));
    expect(devices.single.name, 'Keyboard');
    expect(devices.single.type, DeviceType.keyboard);
  });
}
