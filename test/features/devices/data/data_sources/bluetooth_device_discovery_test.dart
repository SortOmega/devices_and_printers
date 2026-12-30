import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/bluetooth_device_discovery.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/system_command_runner.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';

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
  test('loads Bluetooth details and marks active devices', () async {
    final commandRunner = FakeCommandRunner({
      'bluetoothctl devices': const CommandResult(
        stdout:
            'Device AA:BB:CC:DD:EE:01 Desk keyboard\n'
            'Device AA:BB:CC:DD:EE:02 Travel mouse\n',
        stderr: '',
        exitCode: 0,
      ),
      'bluetoothctl devices Connected': const CommandResult(
        stdout: 'Device AA:BB:CC:DD:EE:01 Desk keyboard\n',
        stderr: '',
        exitCode: 0,
      ),
      'bluetoothctl info AA:BB:CC:DD:EE:01': const CommandResult(
        stdout: 'Name: Desk keyboard\nIcon: input-keyboard\n',
        stderr: '',
        exitCode: 0,
      ),
      'bluetoothctl info AA:BB:CC:DD:EE:02': const CommandResult(
        stdout: 'Name: Travel mouse\nIcon: input-mouse\n',
        stderr: '',
        exitCode: 0,
      ),
    });
    final discovery = BluetoothDeviceDiscovery(commandRunner);

    final devices = await discovery.discover();

    expect(devices, hasLength(2));
    expect(devices.first.type, DeviceType.keyboard);
    expect(devices.first.status, DeviceStatus.active);
    expect(devices.last.type, DeviceType.mouse);
    expect(devices.last.status, DeviceStatus.disconnected);
    expect(
      commandRunner.commands,
      containsAll([
        'bluetoothctl devices',
        'bluetoothctl devices Connected',
        'bluetoothctl info AA:BB:CC:DD:EE:01',
        'bluetoothctl info AA:BB:CC:DD:EE:02',
      ]),
    );
  });

  test(
    'does not request per-device details when no devices are present',
    () async {
      final commandRunner = FakeCommandRunner(const {});
      final discovery = BluetoothDeviceDiscovery(commandRunner);

      final devices = await discovery.discover();

      expect(devices, isEmpty);
      expect(commandRunner.commands, [
        'bluetoothctl devices',
        'bluetoothctl devices Connected',
      ]);
    },
  );
}
