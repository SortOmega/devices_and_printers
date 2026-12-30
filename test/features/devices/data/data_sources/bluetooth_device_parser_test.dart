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
}
