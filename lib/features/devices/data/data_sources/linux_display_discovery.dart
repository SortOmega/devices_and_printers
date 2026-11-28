import 'dart:io';

import '../../domain/models/device.dart';

class LinuxDisplayDiscovery {
  LinuxDisplayDiscovery({Directory? drmDirectory})
    : _drmDirectory = drmDirectory ?? Directory('/sys/class/drm');

  final Directory _drmDirectory;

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
      final xrandrInfo = _xrandrInfo(xrandrOutput, connectorName);
      final edidInfo = _parseEdid(edid);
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
      final audioComponents = _availableHdmiAudioComponents(audioSinksOutput);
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

  _XrandrInfo _xrandrInfo(String output, String connectorName) {
    final lines = output.split('\n');
    final connectorLine = lines.indexWhere(
      (line) =>
          line.startsWith('$connectorName connected') ||
          line.startsWith('$connectorName connected '),
    );
    if (connectorLine < 0) return const _XrandrInfo();

    final header = lines[connectorLine];
    final resolution = RegExp(r'\b(\d{3,5}x\d{3,5})[+-]\d+[+-]\d+')
        .firstMatch(header)
        ?.group(1);
    final physicalSizeMatch = RegExp(r'(\d+mm)\s+x\s+(\d+mm)')
        .firstMatch(header);
    final physicalSize = physicalSizeMatch == null
        ? null
        : '${physicalSizeMatch.group(1)} x ${physicalSizeMatch.group(2)}';
    String? refreshRate;
    if (resolution != null) {
      for (var index = connectorLine + 1; index < lines.length; index++) {
        final line = lines[index];
        if (line.trim().isEmpty || !line.startsWith(' ')) break;
        if (!line.trimLeft().startsWith(resolution)) continue;
        refreshRate = RegExp(r'(\d+(?:\.\d+)?)\*').firstMatch(line)?.group(1);
        break;
      }
    }
    return _XrandrInfo(
      resolution: resolution,
      refreshRate: refreshRate == null ? null : '$refreshRate Hz',
      physicalSize: physicalSize,
    );
  }

  _EdidInfo _parseEdid(List<int>? bytes) {
    const header = [0x00, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00];
    if (bytes == null || bytes.length < 128 || !_startsWith(bytes, header)) {
      return const _EdidInfo();
    }

    final manufacturerCode = (bytes[8] << 8) | bytes[9];
    final manufacturer = String.fromCharCodes([
      ((manufacturerCode >> 10) & 0x1f) + 64,
      ((manufacturerCode >> 5) & 0x1f) + 64,
      (manufacturerCode & 0x1f) + 64,
    ]);
    final productCode = bytes[10] | (bytes[11] << 8);
    final serial =
        bytes[12] | (bytes[13] << 8) | (bytes[14] << 16) | (bytes[15] << 24);
    return _EdidInfo(
      manufacturer: manufacturer,
      modelName: _descriptorText(bytes, 0xfc),
      productCode: '0x${productCode.toRadixString(16).padLeft(4, '0')}',
      serialNumber: serial == 0 || serial == 0xffffffff
          ? null
          : serial.toString(),
    );
  }

  String? _descriptorText(List<int> edid, int descriptorType) {
    for (var offset = 54; offset + 18 <= 126; offset += 18) {
      if (edid[offset] != 0 ||
          edid[offset + 1] != 0 ||
          edid[offset + 2] != 0 ||
          edid[offset + 3] != descriptorType ||
          edid[offset + 4] != 0) {
        continue;
      }
      final text = String.fromCharCodes(edid.sublist(offset + 5, offset + 18))
          .replaceAll(RegExp(r'[\x00-\x1f]'), '')
          .trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  bool _startsWith(List<int> value, List<int> prefix) {
    for (var index = 0; index < prefix.length; index++) {
      if (value[index] != prefix[index]) return false;
    }
    return true;
  }

  List<DeviceComponent> _availableHdmiAudioComponents(String output) {
    final components = <DeviceComponent>[];
    var section = <String>[];

    void addSection() {
      if (section.isEmpty) return;
      final name = _field(section, 'Name');
      final description = _field(section, 'Description');
      final sampleSpecification = _field(section, 'Sample Specification');
      final channelMap = _field(section, 'Channel Map');
      final state = _field(section, 'State');
      final availableHdmiPort = section.any((line) {
        final normalizedLine = line.toLowerCase();
        return normalizedLine.contains('available') &&
            !normalizedLine.contains('not available') &&
            !normalizedLine.contains('unavailable') &&
            RegExp(r'(HDMI|DisplayPort)', caseSensitive: false).hasMatch(line);
      });
      final looksLikeHdmiSink = RegExp(
        r'(HDMI|DisplayPort)',
        caseSensitive: false,
      ).hasMatch('${name ?? ''} ${description ?? ''}');
      if (!availableHdmiPort || !looksLikeHdmiSink || name == null) return;

      final id = 'audio:$name';
      final additionalDetails = <String, String>{
        'audioSampleSpecification': ?sampleSpecification,
        'audioChannelMap': ?channelMap,
        'audioSinkState': ?state,
      };
      components.add(
        DeviceComponent(
          id: id,
          name: description ?? name,
          type: DeviceType.speaker,
          connection: DeviceConnection.hdmi,
          status: DeviceStatus.active,
          details: sampleSpecification,
          connectionPort: 'HDMI audio',
          additionalDetails: additionalDetails,
        ),
      );
    }

    for (final line in output.split('\n')) {
      if (RegExp(r'^Sink #').hasMatch(line)) {
        addSection();
        section = [line];
      } else if (section.isNotEmpty) {
        section.add(line);
      }
    }
    addSection();
    return components;
  }

  String? _field(List<String> section, String field) {
    final pattern = RegExp('^\\s*$field:\\s*(.*?)\\s*\$', caseSensitive: false);
    for (final line in section) {
      final match = pattern.firstMatch(line);
      if (match != null) return match.group(1);
    }
    return null;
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

class _EdidInfo {
  const _EdidInfo({
    this.manufacturer,
    this.modelName,
    this.productCode,
    this.serialNumber,
  });

  final String? manufacturer;
  final String? modelName;
  final String? productCode;
  final String? serialNumber;
}

class _XrandrInfo {
  const _XrandrInfo({this.resolution, this.refreshRate, this.physicalSize});

  final String? resolution;
  final String? refreshRate;
  final String? physicalSize;
}
