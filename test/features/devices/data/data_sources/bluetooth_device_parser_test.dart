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

  test(
    'merges a matching local transport but keeps network entries separate',
    () {
      const bluetoothKeyboard = Device(
        id: 'bluetooth:AA:BB:CC:DD:EE:01',
        name: 'Office Keyboard',
        type: DeviceType.keyboard,
        connection: DeviceConnection.bluetooth,
        status: DeviceStatus.disconnected,
      );
      const usbKeyboard = Device(
        id: 'usb:keyboard',
        name: 'Office Keyboard',
        type: DeviceType.keyboard,
        connection: DeviceConnection.usb,
        status: DeviceStatus.active,
      );
      const networkKeyboard = Device(
        id: 'network:keyboard',
        name: 'Office Keyboard',
        type: DeviceType.networkDevice,
        connection: DeviceConnection.network,
        status: DeviceStatus.active,
      );

      final devices = parser.mergeEquivalentDevices([
        bluetoothKeyboard,
        usbKeyboard,
        networkKeyboard,
      ]);

      expect(devices, hasLength(2));
      expect(devices.first.id, usbKeyboard.id);
      expect(devices.first.hasBluetoothConnection, isTrue);
      expect(devices.first.components, hasLength(2));
      expect(devices.last.id, networkKeyboard.id);
    },
  );
}
