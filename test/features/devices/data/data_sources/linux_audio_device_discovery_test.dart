import 'package:devices_and_printers/features/devices/data/data_sources/linux_audio_device_discovery.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/system_command_runner.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCommandRunner implements SystemCommandRunner {
  FakeCommandRunner(this.results);

  final Map<String, CommandResult> results;
  final List<String> commands = [];

  @override
  Future<CommandResult> run(String command, List<String> arguments) async {
    final key = '$command ${arguments.join(' ')}';
    commands.add(key);
    return results[key] ??
        const CommandResult(stdout: '', stderr: '', exitCode: 0);
  }
}

void main() {
  test('discovers grouped audio devices and preserves sink output', () async {
    const sinksOutput =
        'Sink #12\n'
        '\tName: alsa_output.pci.Headphones_sink\n'
        '\tDescription: Built-in Audio Headphones\n'
        '\tPorts:\n'
        '\t\t[Out] Headphones: Headphones (available)\n';
    final commandRunner = FakeCommandRunner({
      'pactl list sinks': const CommandResult(
        stdout: sinksOutput,
        stderr: '',
        exitCode: 0,
      ),
      'pactl list sources': const CommandResult(
        stdout:
            'Source #15\n'
            '\tName: alsa_input.pci.Headset_source\n'
            '\tDescription: Built-in Audio Headset Microphone\n'
            '\tPorts:\n'
            '\t\t[In] Headset: Headset (available)\n',
        stderr: '',
        exitCode: 0,
      ),
    });
    final discovery = LinuxAudioDeviceDiscovery(commandRunner);

    final result = await discovery.discover();

    expect(result.devices, hasLength(1));
    expect(result.devices.single.type, DeviceType.headset);
    expect(result.devices.single.components, hasLength(2));
    expect(result.sinksOutput, sinksOutput);
    expect(
      commandRunner.commands,
      containsAll(['pactl list sinks', 'pactl list sources']),
    );
  });

  test(
    'returns an empty device list when audio output has no available ports',
    () async {
      final discovery = LinuxAudioDeviceDiscovery(FakeCommandRunner(const {}));

      final result = await discovery.discover();

      expect(result.devices, isEmpty);
      expect(result.sinksOutput, isEmpty);
    },
  );
}
