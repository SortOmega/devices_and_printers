import '../../domain/models/device.dart';

class LinuxAudioDeviceParser {
  const LinuxAudioDeviceParser();

  List<Device> parse(String sinksOutput, String sourcesOutput) {
    final components = [
      ..._parseAudioPorts(
        sinksOutput,
        sectionPattern: RegExp(r'^Sink #'),
        deviceType: DeviceType.headset,
        portPattern: RegExp(
          r'\[Out\]\s+(Headphones|Headset)\b',
          caseSensitive: false,
        ),
        excludedNamePattern: RegExp(r'\.monitor\b', caseSensitive: false),
      ),
      ..._parseAudioPorts(
        sourcesOutput,
        sectionPattern: RegExp(r'^Source #'),
        deviceType: DeviceType.microphone,
        portPattern: RegExp(
          r'\[In\]\s+(Headset|Headset Microphone|Microphone|Mic)\b',
          caseSensitive: false,
        ),
        excludedNamePattern: RegExp(r'\.monitor\b', caseSensitive: false),
      ),
    ];
    final groups = <String, List<Device>>{};
    for (final component in components) {
      groups.putIfAbsent(_audioGroupKey(component.id), () => []).add(component);
    }

    return [for (final group in groups.values) _combineAudioDevices(group)];
  }

  String _audioGroupKey(String id) {
    final name = id.replaceFirst('audio:', '').toLowerCase();
    final isHeadsetPath =
        name.contains('headphone') || name.contains('headset');
    final normalized = name
        .replaceAll(RegExp(r'^alsa_(output|input)\.'), '')
        .replaceAll(RegExp(r'_(sink|source)$'), '')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
    final withoutRole = normalized
        .replaceAll(RegExp(r'\b(headphones?|headset|microphone|mic)\b'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return isHeadsetPath ? withoutRole : '$withoutRole audio';
  }

  Device _combineAudioDevices(List<Device> devices) {
    if (devices.length == 1) {
      return devices.single.copyWith(
        components: [devices.single.toComponent()],
      );
    }
    final hasMicrophone = devices.any(
      (device) => device.type == DeviceType.microphone,
    );
    final first = devices.first;
    return Device(
      id: 'audio-group:${_audioGroupKey(first.id)}',
      name: first.name,
      type: hasMicrophone ? DeviceType.headset : first.type,
      connection: first.connection,
      status: devices.any((device) => device.status == DeviceStatus.active)
          ? DeviceStatus.active
          : DeviceStatus.disconnected,
      components: devices.map((device) => device.toComponent()).toList(),
    );
  }

  List<Device> _parseAudioPorts(
    String output, {
    required RegExp sectionPattern,
    required DeviceType deviceType,
    required RegExp portPattern,
    required RegExp excludedNamePattern,
  }) {
    final devices = <Device>[];
    final sections = output.split('\n');
    var section = <String>[];

    void addSection() {
      if (section.isEmpty) return;

      final name = _audioField(section, 'Name');
      final description = _audioField(section, 'Description');
      final availablePort = section.where(
        (line) =>
            line.contains('available') &&
            portPattern.hasMatch(line) &&
            !line.contains('not available'),
      );
      if (name == null ||
          description == null ||
          excludedNamePattern.hasMatch(name) ||
          availablePort.isEmpty) {
        return;
      }

      final portLine = availablePort.first;
      final portName = portPattern.firstMatch(portLine)?.group(1);
      devices.add(
        Device(
          id: 'audio:$name',
          name: description,
          type: deviceType,
          connection: DeviceConnection.audioJack,
          status: DeviceStatus.active,
          details: portName ?? portLine.trim(),
          connectionPort: portName,
        ),
      );
    }

    for (final line in sections) {
      if (sectionPattern.hasMatch(line)) {
        addSection();
        section = [line];
      } else if (section.isNotEmpty) {
        section.add(line);
      }
    }

    addSection();
    return devices;
  }

  String? _audioField(List<String> section, String field) {
    final prefix = RegExp('^\\s*$field:\\s*(.+)\$');
    for (final line in section) {
      final match = prefix.firstMatch(line);
      if (match != null) return match.group(1);
    }
    return null;
  }
}
