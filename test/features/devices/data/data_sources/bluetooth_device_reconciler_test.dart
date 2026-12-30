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
    );
    const localController = Device(
      id: 'usb:controller',
      name: 'DualSense Wireless Controller',
      type: DeviceType.unknown,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
    );

    final devices = reconciler.mergeEquivalentDevices([
      bluetoothController,
      localController,
    ]);

    expect(devices, hasLength(1));
    expect(devices.single.type, DeviceType.gameConsole);
    expect(devices.single.hasBluetoothConnection, isTrue);
  });
}
