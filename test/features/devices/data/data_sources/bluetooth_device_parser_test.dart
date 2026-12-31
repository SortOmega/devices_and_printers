import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/bluetooth_device_parser.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';

void main() {
  const parser = BluetoothDeviceParser();

  test('returns unique Bluetooth addresses from device output', () {
    final addresses = parser.addresses(
      'Device AA:BB:CC:DD:EE:01 Office keyboard\n'
      'Device AA:BB:CC:DD:EE:01 Office keyboard\n'
      'Device AA:BB:CC:DD:EE:02 Travel mouse\n',
    );

    expect(addresses, ['AA:BB:CC:DD:EE:01', 'AA:BB:CC:DD:EE:02']);
  });

  test(
    'uses Bluetooth metadata and connection output when parsing devices',
    () {
      final devices = parser.parse(
        'Device AA:BB:CC:DD:EE:01 Old keyboard name\n'
            'Device AA:BB:CC:DD:EE:02 Travel mouse\n',
        'Device AA:BB:CC:DD:EE:01 Office Keyboard\n',
        {
          'AA:BB:CC:DD:EE:01':
              'Name: Office Keyboard\nIcon: input-keyboard\nClass: 0x000540\n',
        },
      );

      expect(devices, hasLength(2));
      expect(devices.first.name, 'Office Keyboard');
      expect(devices.first.type, DeviceType.keyboard);
      expect(devices.first.status, DeviceStatus.active);
      expect(devices.last.type, DeviceType.mouse);
      expect(devices.last.status, DeviceStatus.disconnected);
    },
  );

  test('preserves Bluetooth identifiers and service metadata', () {
    final device = parser.parse(
      'Device AA:BB:CC:DD:EE:10 DualSense Wireless Controller\n',
      'Device AA:BB:CC:DD:EE:10 DualSense Wireless Controller\n',
      {
        'AA:BB:CC:DD:EE:10':
            'Device AA:BB:CC:DD:EE:10 (AA:BB:CC:DD:EE:10)\n'
            '\tName: DualSense Wireless Controller\n'
            '\tIcon: input-gaming\n'
            '\tModalias: usb:v054Cp0CE6d0100\n'
            '\tUUID: Human Interface Device (00001124-0000-1000-8000-00805f9b34fb)\n',
      },
    ).single;

    expect(device.additionalDetails['bluetoothAddress'], 'AA:BB:CC:DD:EE:10');
    expect(
      device.additionalDetails['bluetoothModalias'],
      'usb:v054Cp0CE6d0100',
    );
    expect(
      device.additionalDetails['bluetoothUuids'],
      contains('00001124-0000-1000-8000-00805f9b34fb'),
    );
    expect(device.details, contains('00001124-0000-1000-8000-00805f9b34fb'));
  });
}
