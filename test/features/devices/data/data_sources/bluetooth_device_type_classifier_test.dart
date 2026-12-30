import 'package:devices_and_printers/features/devices/data/data_sources/bluetooth_device_type_classifier.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const classifier = BluetoothDeviceTypeClassifier();

  test('classifies supported Bluetooth icons', () {
    expect(
      classifier.classify('Device', 'input-gaming'),
      DeviceType.gameConsole,
    );
    expect(classifier.classify('Device', 'audio-headset'), DeviceType.headset);
    expect(
      classifier.classify('Device', 'audio-microphone'),
      DeviceType.microphone,
    );
    expect(classifier.classify('Device', 'audio-card'), DeviceType.speaker);
    expect(
      classifier.classify('Device', 'input-keyboard'),
      DeviceType.keyboard,
    );
    expect(classifier.classify('Device', 'input-mouse'), DeviceType.mouse);
    expect(classifier.classify('Device', 'video-camera'), DeviceType.camera);
    expect(classifier.classify('Device', 'phone'), DeviceType.phone);
  });

  test('classifies Bluetooth devices by recognizable product names', () {
    expect(
      classifier.classify('Sony DualSense Controller', null),
      DeviceType.gameConsole,
    );
    expect(
      classifier.classify('Living Room Soundbar', null),
      DeviceType.speaker,
    );
    expect(classifier.classify('Wireless Earbuds', null), DeviceType.headset);
  });

  test('returns no classification when metadata has no known signal', () {
    expect(
      classifier.classify('Unknown peripheral', 'network-wireless'),
      isNull,
    );
  });
}
