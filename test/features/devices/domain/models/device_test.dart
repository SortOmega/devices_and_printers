import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'compares device values including unordered metadata and components',
    () {
      const first = Device(
        id: 'usb:headset',
        name: 'Headset',
        type: DeviceType.headset,
        connection: DeviceConnection.usb,
        status: DeviceStatus.active,
        additionalDetails: {'vendorId': '1234', 'productId': 'abcd'},
        components: [
          DeviceComponent(
            id: 'usb:microphone',
            name: 'Microphone',
            type: DeviceType.microphone,
            connection: DeviceConnection.usb,
            status: DeviceStatus.active,
            additionalDetails: {'interface': '1'},
          ),
        ],
      );
      const equivalent = Device(
        id: 'usb:headset',
        name: 'Headset',
        type: DeviceType.headset,
        connection: DeviceConnection.usb,
        status: DeviceStatus.active,
        additionalDetails: {'productId': 'abcd', 'vendorId': '1234'},
        components: [
          DeviceComponent(
            id: 'usb:microphone',
            name: 'Microphone',
            type: DeviceType.microphone,
            connection: DeviceConnection.usb,
            status: DeviceStatus.active,
            additionalDetails: {'interface': '1'},
          ),
        ],
      );

      expect(first, equivalent);
      expect(first.hashCode, equivalent.hashCode);
    },
  );

  test('detects a device status change as a value change', () {
    const active = Device(
      id: 'usb:keyboard',
      name: 'Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
    );
    const disconnected = Device(
      id: 'usb:keyboard',
      name: 'Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.disconnected,
    );

    expect(active, isNot(disconnected));
  });
}
