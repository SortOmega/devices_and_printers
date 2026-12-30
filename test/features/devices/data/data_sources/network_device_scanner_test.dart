import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/network_scan_backend.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/network_device_scanner.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';

void main() {
  test(
    'scans hosts through an injected backend and omits hosts without ports',
    () async {
      final backend = FakeNetworkScanBackend(
        hosts: const ['192.168.1.1', '192.168.1.20', '192.168.1.30'],
        gateway: '192.168.1.1',
        observations: {
          '192.168.1.1': const NetworkHostObservation(
            name: 'gateway.home',
            openPorts: [80, 443],
          ),
          '192.168.1.20': const NetworkHostObservation(
            name: 'office-printer.local',
            openPorts: [80, 631],
          ),
          '192.168.1.30': const NetworkHostObservation(
            name: '192.168.1.30',
            openPorts: [],
          ),
        },
      );
      final scanner = SocketNetworkDeviceScanner(
        ports: const [631, 80],
        timeout: const Duration(seconds: 1),
        backend: backend,
      );

      final devices = await scanner.scan();

      expect(devices, hasLength(2));
      expect(devices[0].type, DeviceType.router);
      expect(devices[0].additionalDetails['confidence'], 'high');
      expect(devices[0].additionalDetails['defaultGateway'], '192.168.1.1');
      expect(devices[1].type, DeviceType.printer);
      expect(devices[1].name, 'office-printer.local');
      expect(devices[1].connectionPort, '80, 631');
      expect(backend.inspectedHosts, backend.hosts);
      expect(backend.requestedPorts, const [631, 80]);
      expect(backend.requestedTimeout, const Duration(seconds: 1));
    },
  );

  test(
    'returns no network devices when no local hosts are available',
    () async {
      final backend = FakeNetworkScanBackend(
        hosts: const [],
        gateway: null,
        observations: const {},
      );
      final scanner = SocketNetworkDeviceScanner(backend: backend);

      expect(await scanner.scan(), isEmpty);
      expect(backend.inspectedHosts, isEmpty);
    },
  );

  test('classifies a default gateway with only web ports as a router', () {
    final classification = classifyNetworkDevice(
      identity: '_gateway',
      openPorts: [80, 443],
      gateway: '192.168.101.1',
      host: '192.168.101.1',
    );

    expect(classification.type, DeviceType.router);
    expect(classification.confidence, 'high');
  });

  test('does not classify a web-only host as a printer', () {
    final classification = classifyNetworkDevice(
      identity: 'unknown-host',
      openPorts: [80, 443],
      gateway: '192.168.101.1',
      host: '192.168.101.26',
    );

    expect(classification.type, DeviceType.networkDevice);
    expect(classification.confidence, 'low');
  });

  test('requires a printing service for printer classification', () {
    final classification = classifyNetworkDevice(
      identity: 'office-printer',
      openPorts: [80],
      gateway: null,
      host: '192.168.101.26',
    );

    expect(classification.type, DeviceType.networkDevice);
  });

  test('network scanner contract exposes discovered network devices', () async {
    final scanner = FakeNetworkDeviceScanner([
      const Device(
        id: 'network:196.12.0.188',
        name: 'Ejet-1902',
        type: DeviceType.plotter,
        connection: DeviceConnection.network,
        status: DeviceStatus.active,
        details: 'IP: 196.12.0.188; ports: 9100',
      ),
    ]);

    final devices = await scanner.scan();

    expect(devices, hasLength(1));
    expect(devices.single.connection, DeviceConnection.network);
    expect(devices.single.type, DeviceType.plotter);
    expect(devices.single.details, contains('196.12.0.188'));
  });
}

class FakeNetworkScanBackend implements NetworkScanBackend {
  FakeNetworkScanBackend({
    required this.hosts,
    required this.gateway,
    required this.observations,
  });

  final List<String> hosts;
  final String? gateway;
  final Map<String, NetworkHostObservation> observations;
  final List<String> inspectedHosts = [];
  List<int>? requestedPorts;
  Duration? requestedTimeout;

  @override
  Future<List<String>> localIpv4Hosts() async => hosts;

  @override
  Future<String?> defaultGateway() async => gateway;

  @override
  Future<NetworkHostObservation> inspectHost(
    String host, {
    required List<int> ports,
    required Duration timeout,
  }) async {
    inspectedHosts.add(host);
    requestedPorts = ports;
    requestedTimeout = timeout;
    return observations[host]!;
  }
}

class FakeNetworkDeviceScanner implements NetworkDeviceScanner {
  FakeNetworkDeviceScanner(this.devices);

  final List<Device> devices;

  @override
  Future<List<Device>> scan() async => devices;
}
