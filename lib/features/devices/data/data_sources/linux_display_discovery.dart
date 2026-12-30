import 'dart:io';

import '../../domain/models/device.dart';
import 'linux_display_edid_parser.dart';
import 'linux_hdmi_audio_component_parser.dart';
import 'linux_display_mode_parser.dart';

class LinuxDisplayDiscovery {
  LinuxDisplayDiscovery({Directory? drmDirectory})
    : _drmDirectory = drmDirectory ?? Directory('/sys/class/drm');

  final Directory _drmDirectory;
  final _edidParser = const LinuxDisplayEdidParser();
  final _hdmiAudioComponentParser = const LinuxHdmiAudioComponentParser();
  final _modeParser = const LinuxDisplayModeParser();

  Future<List<Device>> discover({
    required String xrandrOutput,
    required String audioSinksOutput,
  }) async {
    if (!await _drmDirectory.exists()) return const [];
    final displays = <_DetectedDisplay>[];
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
      final model = edidInfo.modelName;
      final displayType = _displayType(model);
      final displayConnection = _displayConnection(connectorName);
      final displayName = model?.isNotEmpty == true ? model! : connectorName;
      final details = <String, String>{
        'displayConnector': connectorName,
        if (edidInfo.manufacturer != null)
          'displayManufacturer': edidInfo.manufacturer!,
        if (model != null && model.isNotEmpty) 'displayModel': model,
        if (xrandrInfo.resolution != null)
          'displayResolution': xrandrInfo.resolution!,
        if (xrandrInfo.refreshRate != null)
          'displayRefreshRate': xrandrInfo.refreshRate!,
        if (supportedModes.isNotEmpty)
          'displaySupportedResolutions': supportedModes.join(', '),
        if (xrandrInfo.physicalSize != null)
          'displayPhysicalSize': xrandrInfo.physicalSize!,
        if (edidInfo.productCode != null)
          'displayProductCode': edidInfo.productCode!,
        if (edidInfo.serialNumber != null)
          'displaySerialNumber': edidInfo.serialNumber!,
      };
      final videoComponent = DeviceComponent(
        id: 'display:$connectorName:video',
        name: displayName,
        type: displayType,
        connection: displayConnection,
        status: DeviceStatus.active,
        details: 'EDID video display',
        connectionPort: connectorName,
        additionalDetails: details,
      );
      displays.add(
        _DetectedDisplay(
          device: Device(
            id: 'display:$connectorName',
            name: displayName,
            type: displayType,
            connection: displayConnection,
            status: DeviceStatus.active,
            details: connectorName,
            connectionPort: connectorName,
            vendor: edidInfo.manufacturer,
            additionalDetails: details,
            components: [videoComponent],
          ),
          connectorName: connectorName,
        ),
      );
    }

    final hdmiDisplays = displays
        .where(
          (display) => display.connectorName.toLowerCase().contains('hdmi'),
        )
        .toList();
    if (hdmiDisplays.length == 1) {
      final audioComponents = _hdmiAudioComponentParser.parse(audioSinksOutput);
      if (audioComponents.isNotEmpty) {
        final display = hdmiDisplays.single;
        final index = displays.indexOf(display);
        final components = [...display.device.components, ...audioComponents];
        displays[index] = _DetectedDisplay(
          device: _copyDeviceWithComponents(display.device, components),
          connectorName: display.connectorName,
        );
      }
    }
    return displays.map((display) => display.device).toList();
  }

  DeviceConnection _displayConnection(String connectorName) {
    if (RegExp(
      r'^(eDP|LVDS|DSI)(?:-|$)',
      caseSensitive: false,
    ).hasMatch(connectorName)) {
      return DeviceConnection.integrated;
    }
    if (RegExp(r'^HDMI(?:-|$)', caseSensitive: false).hasMatch(connectorName)) {
      return DeviceConnection.hdmi;
    }
    if (RegExp(
      r'^(DP|DisplayPort)(?:-|$)',
      caseSensitive: false,
    ).hasMatch(connectorName)) {
      return DeviceConnection.displayPort;
    }
    return DeviceConnection.unknown;
  }

  DeviceType _displayType(String? modelName) {
    final name = modelName?.toLowerCase() ?? '';
    if (RegExp(
      r'\b(smart\s*tv|google\s*tv|android\s*tv|webos|tizen|fire\s*tv|roku\s*tv)\b',
    ).hasMatch(name)) {
      return DeviceType.smartTv;
    }
    if (RegExp(r'\b(tv|hdtv|bravia|regza|aquos|viera)\b').hasMatch(name)) {
      return DeviceType.television;
    }
    return DeviceType.monitor;
  }

  Device _copyDeviceWithComponents(
    Device device,
    List<DeviceComponent> components,
  ) {
    return Device(
      id: device.id,
      name: device.name,
      type: device.type,
      connection: device.connection,
      status: device.status,
      details: device.details,
      vendor: device.vendor,
      connectionPort: device.connectionPort,
      additionalDetails: device.additionalDetails,
      components: components,
    );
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

class _DetectedDisplay {
  const _DetectedDisplay({required this.device, required this.connectorName});

  final Device device;
  final String connectorName;
}
