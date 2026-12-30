import '../../domain/models/device.dart';

class LinuxHdmiAudioComponentParser {
  const LinuxHdmiAudioComponentParser();

  List<DeviceComponent> parse(String output) {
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

      components.add(
        DeviceComponent(
          id: 'audio:$name',
          name: description ?? name,
          type: DeviceType.speaker,
          connection: DeviceConnection.hdmi,
          status: DeviceStatus.active,
          details: sampleSpecification,
          connectionPort: 'HDMI audio',
          additionalDetails: {
            'audioSampleSpecification': ?sampleSpecification,
            'audioChannelMap': ?channelMap,
            'audioSinkState': ?state,
          },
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
}
