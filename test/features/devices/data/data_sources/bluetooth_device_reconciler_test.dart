import 'package:devices_and_printers/features/devices/data/data_sources/bluetooth_device_reconciler.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const reconciler = BluetoothDeviceReconciler();

  test('merges matching local transport while preserving network entries', () {
    const bluetoothKeyboard = Device(
      id: 'bluetooth:AA:BB:CC:DD:EE:01',
      name: 'Office Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.bluetooth,
      status: DeviceStatus.disconnected,
      additionalDetails: {'bluetoothModalias': 'usb:v1234p5678d0100'},
    );
    const usbKeyboard = Device(
      id: 'usb:keyboard',
      name: 'Office Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
      additionalDetails: {'usbVendorId': '1234', 'usbProductId': '5678'},
    );
    const networkKeyboard = Device(
      id: 'network:keyboard',
      name: 'Office Keyboard',
      type: DeviceType.networkDevice,
      connection: DeviceConnection.network,
      status: DeviceStatus.active,
    );

    final devices = reconciler.mergeEquivalentDevices([
      bluetoothKeyboard,
      usbKeyboard,
      networkKeyboard,
    ]);

    expect(devices, hasLength(2));
    expect(devices.first.id, usbKeyboard.id);
    expect(devices.first.hasBluetoothConnection, isTrue);
    expect(devices.first.status, DeviceStatus.active);
    expect(devices.first.components, hasLength(2));
    expect(devices.last.id, networkKeyboard.id);
  });

  test('does not merge devices just because their names overlap', () {
    const bluetoothSpeaker = Device(
      id: 'bluetooth:AA:BB:CC:DD:EE:02',
      name: 'Living Room Speaker',
      type: DeviceType.speaker,
      connection: DeviceConnection.bluetooth,
      status: DeviceStatus.disconnected,
    );
    const localSpeaker = Device(
      id: 'usb:speaker',
      name: 'Living Room Studio Speaker',
      type: DeviceType.speaker,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
    );

    final devices = reconciler.mergeEquivalentDevices([
      bluetoothSpeaker,
      localSpeaker,
    ]);

    expect(devices, hasLength(2));
    expect(devices.first.id, bluetoothSpeaker.id);
    expect(devices.last.id, localSpeaker.id);
  });

  test('does not merge equal names with different device types', () {
    const bluetoothKeyboard = Device(
      id: 'bluetooth:AA:BB:CC:DD:EE:03',
      name: 'Shared Device',
      type: DeviceType.keyboard,
      connection: DeviceConnection.bluetooth,
      status: DeviceStatus.disconnected,
    );
    const localMouse = Device(
      id: 'usb:mouse',
      name: 'Shared Device',
      type: DeviceType.mouse,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
    );

    final devices = reconciler.mergeEquivalentDevices([
      bluetoothKeyboard,
      localMouse,
    ]);

    expect(devices, hasLength(2));
    expect(devices.map((device) => device.id), [
      bluetoothKeyboard.id,
      localMouse.id,
    ]);
  });

  test('uses the classified transport type when the local type is unknown', () {
    const bluetoothController = Device(
      id: 'bluetooth:AA:BB:CC:DD:EE:04',
      name: 'DualSense Wireless Controller',
      type: DeviceType.gameConsole,
      connection: DeviceConnection.bluetooth,
      status: DeviceStatus.active,
      additionalDetails: {'bluetoothModalias': 'usb:v054Cp0CE6d0100'},
    );
    const localController = Device(
      id: 'usb:controller',
      name: 'DualSense Wireless Controller',
      type: DeviceType.unknown,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
      additionalDetails: {'usbVendorId': '054c', 'usbProductId': '0ce6'},
    );

    final devices = reconciler.mergeEquivalentDevices([
      bluetoothController,
      localController,
    ]);

    expect(devices, hasLength(1));
    expect(devices.single.type, DeviceType.gameConsole);
    expect(devices.single.hasBluetoothConnection, isTrue);
  });

  test(
    'matches different names using Bluetooth modalias and USB identifiers',
    () {
      const bluetoothController = Device(
        id: 'bluetooth:AA:BB:CC:DD:EE:05',
        name: 'DualSense Wireless Controller',
        type: DeviceType.gameConsole,
        connection: DeviceConnection.bluetooth,
        status: DeviceStatus.active,
        additionalDetails: {'bluetoothModalias': 'usb:v054Cp0CE6d0100'},
      );
      const usbController = Device(
        id: 'usb:054c:0ce6:DUALSENSE-001',
        name: 'Sony Interactive Entertainment Wireless Controller',
        type: DeviceType.unknown,
        connection: DeviceConnection.usb,
        status: DeviceStatus.active,
        additionalDetails: {'usbVendorId': '054c', 'usbProductId': '0ce6'},
      );

      final devices = reconciler.mergeEquivalentDevices([
        bluetoothController,
        usbController,
      ]);

      expect(devices, hasLength(1));
      expect(devices.single.id, usbController.id);
      expect(devices.single.type, DeviceType.gameConsole);
      expect(devices.single.components, hasLength(2));
    },
  );

  test('does not merge when hardware identity is ambiguous', () {
    const bluetoothController = Device(
      id: 'bluetooth:AA:BB:CC:DD:EE:06',
      name: 'DualSense Wireless Controller',
      type: DeviceType.gameConsole,
      connection: DeviceConnection.bluetooth,
      status: DeviceStatus.active,
      additionalDetails: {'bluetoothModalias': 'usb:v054Cp0CE6d0100'},
    );
    const firstUsbController = Device(
      id: 'usb:054c:0ce6:one',
      name: 'Sony Wireless Controller A',
      type: DeviceType.gameConsole,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
      additionalDetails: {'usbVendorId': '054c', 'usbProductId': '0ce6'},
    );
    const secondUsbController = Device(
      id: 'usb:054c:0ce6:two',
      name: 'Sony Wireless Controller B',
      type: DeviceType.gameConsole,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
      additionalDetails: {'usbVendorId': '054c', 'usbProductId': '0ce6'},
    );

    final devices = reconciler.mergeEquivalentDevices([
      bluetoothController,
      firstUsbController,
      secondUsbController,
    ]);

    expect(devices, hasLength(3));
    expect(devices.map((device) => device.id), [
      bluetoothController.id,
      firstUsbController.id,
      secondUsbController.id,
    ]);
    expect(devices.every((device) => device.components.isEmpty), isTrue);
  });

  test('does not merge exact names without an identity signal', () {
    const bluetoothKeyboard = Device(
      id: 'bluetooth:AA:BB:CC:DD:EE:07',
      name: 'Office Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.bluetooth,
      status: DeviceStatus.active,
    );
    const usbKeyboard = Device(
      id: 'usb:keyboard',
      name: 'Office Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
    );

    final devices = reconciler.mergeEquivalentDevices([
      bluetoothKeyboard,
      usbKeyboard,
    ]);

    expect(devices, hasLength(2));
  });
}
