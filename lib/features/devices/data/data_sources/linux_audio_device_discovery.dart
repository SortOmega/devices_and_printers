import '../../domain/models/device.dart';
import 'linux_audio_device_parser.dart';
import 'system_command_runner.dart';

class LinuxAudioDiscoveryResult {
  const LinuxAudioDiscoveryResult({
    required this.devices,
    required this.sinksOutput,
  });

  final List<Device> devices;
  final String sinksOutput;
}

class LinuxAudioDeviceDiscovery {
  LinuxAudioDeviceDiscovery(this._commandRunner);

  final SystemCommandRunner _commandRunner;
  final _parser = const LinuxAudioDeviceParser();

  Future<LinuxAudioDiscoveryResult> discover() async {
    final results = await Future.wait([
      _commandRunner.run('pactl', ['list', 'sinks']),
      _commandRunner.run('pactl', ['list', 'sources']),
    ]);
    final sinksOutput = results[0].stdout;
    return LinuxAudioDiscoveryResult(
      devices: _parser.parse(sinksOutput, results[1].stdout),
      sinksOutput: sinksOutput,
    );
  }
}
