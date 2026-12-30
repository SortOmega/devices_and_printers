import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/linux_audio_device_parser.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';

void main() {
  const parser = LinuxAudioDeviceParser();

  test('groups available headphone and microphone ports into one headset', () {
    final devices = parser.parse(
      'Sink #12\n'
          '\tName: alsa_output.pci.Headphones_sink\n'
          '\tDescription: Built-in Audio Headphones\n'
          '\tPorts:\n'
          '\t\t[Out] Headphones: Headphones (available)\n'
          'Sink #13\n'
          '\tName: alsa_output.pci.HDMI_sink\n'
          '\tDescription: HDMI Output\n'
          '\tPorts:\n'
          '\t\t[Out] HDMI: HDMI (available)\n'
          'Sink #14\n'
          '\tName: alsa_output.pci.Unavailable_sink\n'
          '\tDescription: Unavailable Headset\n'
          '\tPorts:\n'
          '\t\t[Out] Headset: Headset (not available)\n',
      'Source #15\n'
          '\tName: alsa_input.pci.Headset_source\n'
          '\tDescription: Built-in Audio Headset Microphone\n'
          '\tPorts:\n'
          '\t\t[In] Headset: Headset (available)\n'
          'Source #16\n'
          '\tName: alsa_input.pci.Digital_source\n'
          '\tDescription: Built-in Digital Microphone\n'
          '\tPorts:\n'
          '\t\t[In] Mic1: Mic1 (available)\n'
          'Source #17\n'
          '\tName: alsa_input.pci.Headset.monitor\n'
          '\tDescription: Headset Monitor\n'
          '\tPorts:\n'
          '\t\t[In] Headset: Headset (available)\n',
    );

    expect(devices, hasLength(1));
    expect(devices.single.type, DeviceType.headset);
    expect(devices.single.connection, DeviceConnection.audioJack);
    expect(devices.single.components, hasLength(2));
    expect(
      devices.single.components.map((component) => component.type),
      containsAll([DeviceType.headset, DeviceType.microphone]),
    );
    expect(
      devices.single.components.map((component) => component.connectionPort),
      containsAll(['Headphones', 'Headset']),
    );
  });

  test('keeps an available microphone as a single-component device', () {
    final devices = parser.parse(
      '',
      'Source #21\n'
          '\tName: alsa_input.usb.Standalone_Mic_source\n'
          '\tDescription: USB Microphone\n'
          '\tPorts:\n'
          '\t\t[In] Microphone: Microphone (available)\n',
    );

    expect(devices, hasLength(1));
    expect(devices.single.type, DeviceType.microphone);
    expect(devices.single.components, hasLength(1));
    expect(devices.single.components.single.connectionPort, 'Microphone');
  });
}
