import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/socket_network_scan_backend.dart';

void main() {
  test('reads the default gateway from the Linux route table', () async {
    final backend = NetworkScanBackend.socket(
      readRouteTable: () async => '''
Iface  Destination Gateway    Flags RefCnt Use Metric Mask       MTU Window IRTT
eth0   00000000    0101A8C0   0003  0      0   100    00000000   0   0      0
eth0   0001A8C0    0201A8C0   0001  0      0   100    00FFFFFF   0   0      0
''',
    );

    final gateway = await backend.defaultGateway();

    expect(gateway, '192.168.1.1');
  });

  test('ignores default routes that are down or have no gateway', () async {
    final backend = NetworkScanBackend.socket(
      readRouteTable: () async => '''
Iface  Destination Gateway    Flags RefCnt Use Metric Mask       MTU Window IRTT
eth0   00000000    0101A8C0   0000  0      0   100    00000000   0   0      0
wlan0  00000000    00000000   0003  0      0   600    00000000   0   0      0
eth1   00000000    malformed  0003  0      0   200    00000000   0   0      0
''',
    );

    expect(await backend.defaultGateway(), isNull);
  });

  test('returns no gateway when the route table cannot be read', () async {
    final backend = NetworkScanBackend.socket(
      readRouteTable: () async => throw const FileSystemException('missing'),
    );

    expect(await backend.defaultGateway(), isNull);
  });

  test(
    'an empty port list returns the host without performing name lookup',
    () async {
      final backend = NetworkScanBackend.socket();

      final observation = await backend.inspectHost(
        '192.168.1.20',
        ports: const [],
        timeout: const Duration(milliseconds: 100),
      );

      expect(observation.name, '192.168.1.20');
      expect(observation.openPorts, isEmpty);
    },
  );
}
