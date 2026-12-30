import 'package:devices_and_printers/features/devices/data/data_sources/linux_system_device_discovery.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/system_command_runner.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCommandRunner implements SystemCommandRunner {
  FakeCommandRunner(this.results);

  final Map<String, CommandResult> results;
  final List<String> commands = [];

  @override
  Future<CommandResult> run(String command, List<String> arguments) async {
    final key = arguments.isEmpty ? command : '$command ${arguments.join(' ')}';
    commands.add(key);
    return results[key] ??
        const CommandResult(stdout: '', stderr: '', exitCode: 0);
  }
}

void main() {
  test('combines local USB and saved Bluetooth devices', () async {
    final commandRunner = FakeCommandRunner({
      'lsusb': const CommandResult(
        stdout: 'Bus 001 Device 004: ID 1234:5678 Example Keyboard\n',
        stderr: '',
        exitCode: 0,
      ),
      'bluetoothctl devices': const CommandResult(
        stdout: 'Device AA:BB:CC:DD:EE:01 Desk Speaker\n',
        stderr: '',
        exitCode: 0,
      ),
      'bluetoothctl devices Connected': const CommandResult(
        stdout: '',
        stderr: '',
        exitCode: 0,
      ),
      'bluetoothctl info AA:BB:CC:DD:EE:01': const CommandResult(
        stdout: 'Name: Desk Speaker\nIcon: audio-card\n',
        stderr: '',
        exitCode: 0,
      ),
    });
    final discovery = LinuxSystemDeviceDiscovery(commandRunner: commandRunner);

    final devices = await discovery.discover();

    expect(
      devices.map((device) => device.type),
      containsAll([DeviceType.keyboard, DeviceType.speaker]),
    );
    expect(
      commandRunner.commands,
      containsAll([
        'lpstat -p -v',
        'lsusb',
        'pactl list sinks',
        'pactl list sources',
        'xrandr --current --query',
        'bluetoothctl devices',
        'bluetoothctl devices Connected',
      ]),
    );
  });
}
