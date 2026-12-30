import 'dart:io';

import '../../domain/models/device.dart';
import 'linux_display_device_factory.dart';
import 'linux_display_edid_parser.dart';
import 'linux_hdmi_audio_component_parser.dart';
import 'linux_display_mode_parser.dart';

class LinuxDisplayDiscovery {
  LinuxDisplayDiscovery({Directory? drmDirectory})
    : _drmDirectory = drmDirectory ?? Directory('/sys/class/drm');

  final Directory _drmDirectory;
  final _deviceFactory = const LinuxDisplayDeviceFactory();
  final _edidParser = const LinuxDisplayEdidParser();
  final _hdmiAudioComponentParser = const LinuxHdmiAudioComponentParser();
  final _modeParser = const LinuxDisplayModeParser();

  Future<List<Device>> discover({
    required String xrandrOutput,
    required String audioSinksOutput,
  }) async {
    if (!await _drmDirectory.exists()) return const [];
    final displays = <Device>[];
    await for (final entity in _drmDirectory.list(followLinks: true)) {
      final path = entity.path;
      final connector = path.split(Platform.pathSeparator).last;
      final connectorMatch = RegExp(r'^card\d+-(.+)$').firstMatch(connector);
      if (connectorMatch == null || entity is! Directory) continue;

      final status = await _readText(File('$path/status'));
      if (status?.trim() != 'connected') continue;

      final connectorName = connectorMatch.group(1)!;
      final edid = await _readBytes(File('$path/edid'));
      final supportedModes = (await _readText(File('$path/modes')) ?? '')
          .split('\n')
          .map((mode) => mode.trim())
          .where((mode) => mode.isNotEmpty)
          .toList();
      final xrandrInfo = _modeParser.parse(xrandrOutput, connectorName);
      final edidInfo = _edidParser.parse(edid);
      displays.add(
        _deviceFactory.create(
          connectorName: connectorName,
          edidInfo: edidInfo,
          supportedModes: supportedModes,
          modeInfo: xrandrInfo,
        ),
      );
    }

    final hdmiDisplays = displays
        .where(
          (display) => (display.additionalDetails['displayConnector'] ?? '')
              .toLowerCase()
              .contains('hdmi'),
        )
        .toList();
    if (hdmiDisplays.length == 1) {
      final audioComponents = _hdmiAudioComponentParser.parse(audioSinksOutput);
      if (audioComponents.isNotEmpty) {
        final display = hdmiDisplays.single;
        final index = displays.indexOf(display);
        final components = [...display.components, ...audioComponents];
        displays[index] = display.copyWith(components: components);
      }
    }
    return displays;
  }

  Future<String?> _readText(File file) async {
    try {
      return await file.readAsString();
    } on FileSystemException {
      return null;
    }
  }

  Future<List<int>?> _readBytes(File file) async {
    try {
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }
}
