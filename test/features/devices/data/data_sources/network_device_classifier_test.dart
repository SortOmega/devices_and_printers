import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/network_device_classifier.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';

void main() {
  test('classifies a default gateway with only web ports as a router', () {
    final classification = classifyNetworkDevice(
      identity: '_gateway',
      openPorts: [80, 443],
      gateway: '192.168.101.1',
      host: '192.168.101.1',
    );

    expect(classification.type, DeviceType.router);
    expect(classification.confidence, NetworkDeviceConfidence.high);
  });

  test('keeps a web-only host as a low-confidence network device', () {
    final classification = classifyNetworkDevice(
      identity: 'unknown-host',
      openPorts: [80, 443],
      gateway: '192.168.101.1',
      host: '192.168.101.26',
    );

    expect(classification.type, DeviceType.networkDevice);
    expect(classification.confidence, NetworkDeviceConfidence.low);
  });

  test('requires a printing service before classifying a plotter', () {
    final classification = classifyNetworkDevice(
      identity: 'office-ejet-plotter',
      openPorts: [9100],
      gateway: null,
      host: '192.168.101.26',
    );

    expect(classification.type, DeviceType.plotter);
    expect(classification.confidence, NetworkDeviceConfidence.high);
  });

  test('prioritizes printing services over router identity', () {
    final classification = classifyNetworkDevice(
      identity: 'office-router-printer',
      openPorts: [631],
      gateway: '192.168.101.26',
      host: '192.168.101.26',
    );

    expect(classification.type, DeviceType.printer);
    expect(classification.confidence, NetworkDeviceConfidence.high);
  });

  test('classifies a strong router hostname signal with medium confidence', () {
    final classification = classifyNetworkDevice(
      identity: 'living-room-router',
      openPorts: [443],
      gateway: null,
      host: '192.168.101.26',
    );

    expect(classification.type, DeviceType.router);
    expect(classification.confidence, NetworkDeviceConfidence.medium);
  });
}
