import 'package:devices_and_printers/features/devices/data/data_sources/linux_hdmi_audio_component_parser.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = LinuxHdmiAudioComponentParser();

  test('creates a speaker component for an available HDMI sink', () {
    final components = parser.parse(
      'Sink #12\n'
      '\tState: SUSPENDED\n'
      '\tName: alsa_output.hdmi-stereo\n'
      '\tDescription: TV HDMI audio output\n'
      '\tSample Specification: s32le 2ch 48000Hz\n'
      '\tChannel Map: front-left,front-right\n'
      'Ports:\n'
      '\t hdmi-output-0: HDMI / DisplayPort (available)\n',
    );

    expect(components, hasLength(1));
    final component = components.single;
    expect(component.id, 'audio:alsa_output.hdmi-stereo');
    expect(component.name, 'TV HDMI audio output');
    expect(component.type, DeviceType.speaker);
    expect(component.connection, DeviceConnection.hdmi);
    expect(component.status, DeviceStatus.active);
    expect(component.connectionPort, 'HDMI audio');
    expect(
      component.additionalDetails['audioSampleSpecification'],
      's32le 2ch 48000Hz',
    );
    expect(
      component.additionalDetails['audioChannelMap'],
      'front-left,front-right',
    );
    expect(component.additionalDetails['audioSinkState'], 'SUSPENDED');
  });

  test('ignores unavailable ports and sinks without HDMI identity', () {
    final components = parser.parse(
      'Sink #1\n'
      '\tName: alsa_output.hdmi-unavailable\n'
      '\tDescription: HDMI output\n'
      'Ports:\n'
      '\t hdmi-output-1: HDMI / DisplayPort (not available)\n'
      'Sink #2\n'
      '\tName: alsa_output.analog-stereo\n'
      '\tDescription: Analog output\n'
      'Ports:\n'
      '\t analog-output-speaker: Speakers (available)\n',
    );

    expect(components, isEmpty);
  });

  test('returns no components for empty sink output', () {
    expect(parser.parse(''), isEmpty);
  });
}
