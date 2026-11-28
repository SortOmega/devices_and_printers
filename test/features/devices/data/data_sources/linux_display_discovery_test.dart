import 'dart:io';

import 'package:devices_and_printers/features/devices/data/data_sources/linux_display_discovery.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory drmDirectory;

  setUp(() async {
    drmDirectory = await Directory.systemTemp.createTemp('drm-test-');
  });

  tearDown(() async {
    await drmDirectory.delete(recursive: true);
  });

  test(
    'discovers a TV from EDID and groups its available HDMI audio',
    () async {
      await _writeConnector(
        drmDirectory,
        'card0-HDMI-A-1',
        status: 'connected',
        modelName: 'HDTV',
        modes: const ['1920x1080', '1280x720'],
      );
      await _writeConnector(
        drmDirectory,
        'card0-HDMI-A-2',
        status: 'disconnected',
        modelName: 'Unused TV',
        modes: const [],
      );

      final devices = await LinuxDisplayDiscovery(drmDirectory: drmDirectory)
          .discover(
            xrandrOutput:
                'HDMI-A-1 connected 1920x1080+0+0 575mm x 323mm\n'
                '   1920x1080 59.96*+\n'
                '   1280x720 60.00\n',
            audioSinksOutput:
                'Sink #12\n'
                '\tState: SUSPENDED\n'
                '\tName: alsa_output.hdmi-stereo\n'
                '\tDescription: TV HDMI audio output\n'
                '\tSample Specification: s32le 2ch 48000Hz\n'
                '\tChannel Map: front-left,front-right\n'
                'Ports:\n'
                '\t hdmi-output-0: HDMI / DisplayPort (available)\n'
                'Sink #13\n'
                '\tName: alsa_output.hdmi-unavailable\n'
                '\tDescription: HDMI 2 output\n'
                'Ports:\n'
                '\t hdmi-output-1: HDMI / DisplayPort (not available)\n',
          );

      expect(devices, hasLength(1));
      final television = devices.single;
      expect(television.id, 'display:HDMI-A-1');
      expect(television.name, 'HDTV');
      expect(television.type, DeviceType.television);
      expect(television.connection, DeviceConnection.hdmi);
      expect(television.additionalDetails['displayResolution'], '1920x1080');
      expect(television.additionalDetails['displayRefreshRate'], '59.96 Hz');
      expect(
        television.additionalDetails['displaySupportedResolutions'],
        '1920x1080, 1280x720',
      );
      expect(
        television.additionalDetails['displayPhysicalSize'],
        '575mm x 323mm',
      );
      expect(television.components, hasLength(2));
      expect(television.components.last.type, DeviceType.speaker);
      expect(
        television
            .components
            .last
            .additionalDetails['audioSampleSpecification'],
        's32le 2ch 48000Hz',
      );
    },
  );

  test(
    'classifies generic displays as monitors and recognizes Smart TVs',
    () async {
      await _writeConnector(
        drmDirectory,
        'card0-DP-1',
        status: 'connected',
        modelName: 'Dell U2723QE',
        modes: const ['3840x2160'],
      );
      await _writeConnector(
        drmDirectory,
        'card0-HDMI-A-1',
        status: 'connected',
        modelName: 'Google TV',
        modes: const ['3840x2160'],
      );

      final devices = await LinuxDisplayDiscovery(drmDirectory: drmDirectory)
          .discover(xrandrOutput: '', audioSinksOutput: '');

      expect(
        devices.singleWhere((device) => device.name == 'Dell U2723QE').type,
        DeviceType.monitor,
      );
      expect(
        devices.singleWhere((device) => device.name == 'Google TV').type,
        DeviceType.smartTv,
      );
    },
  );

  test('marks eDP panels as integrated and preserves their port', () async {
    await _writeConnector(
      drmDirectory,
      'card0-eDP-1',
      status: 'connected',
      modelName: 'Built-in Display',
      modes: const ['1920x1080'],
    );

    final devices = await LinuxDisplayDiscovery(drmDirectory: drmDirectory)
        .discover(
          xrandrOutput: 'eDP-1 connected 1920x1080+0+0\n  1920x1080 60.00*+\n',
          audioSinksOutput: '',
        );

    final display = devices.single;
    expect(display.connection, DeviceConnection.integrated);
    expect(display.connectionPort, 'eDP-1');
    expect(display.additionalDetails['displayConnector'], 'eDP-1');
    expect(display.components.single.connection, DeviceConnection.integrated);
    expect(display.components.single.connectionPort, 'eDP-1');
  });
}

Future<void> _writeConnector(
  Directory root,
  String name, {
  required String status,
  required String modelName,
  required List<String> modes,
}) async {
  final connector = Directory('${root.path}/$name');
  await connector.create(recursive: true);
  await File('${connector.path}/status').writeAsString(status);
  await File('${connector.path}/modes').writeAsString(modes.join('\n'));
  await File('${connector.path}/edid').writeAsBytes(_edid(modelName));
}

List<int> _edid(String modelName) {
  final bytes = List<int>.filled(128, 0);
  const header = [0x00, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00];
  bytes.setRange(0, header.length, header);
  bytes[8] = 0x4c;
  bytes[9] = 0x2d;
  bytes[10] = 0x34;
  bytes[11] = 0x12;
  bytes[21] = 60;
  bytes[22] = 34;
  const nameDescriptorOffset = 54;
  bytes[nameDescriptorOffset + 3] = 0xfc;
  final nameBytes = modelName.codeUnits.take(13).toList();
  bytes.setRange(
    nameDescriptorOffset + 5,
    nameDescriptorOffset + 5 + nameBytes.length,
    nameBytes,
  );
  bytes[127] =
      (256 - bytes.take(127).fold<int>(0, (sum, byte) => sum + byte) % 256) %
      256;
  return bytes;
}
