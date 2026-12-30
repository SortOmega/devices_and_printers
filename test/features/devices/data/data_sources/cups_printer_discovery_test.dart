import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/cups_printer_discovery.dart';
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
  test(
    'loads configured descriptions and returns parsed printer devices',
    () async {
      final commandRunner = FakeCommandRunner({
        'lpstat -l -p Office_Queue': const CommandResult(
          stdout: 'Description: Shared office printer\n',
          stderr: '',
          exitCode: 0,
        ),
        'lpstat -l -p PLOTTER_Main': const CommandResult(
          stdout: 'Description:   \n',
          stderr: '',
          exitCode: 0,
        ),
      });
      final discovery = CupsPrinterDiscovery(commandRunner);

      final devices = await discovery.discover(
        'printer Office_Queue is idle. enabled since today\n'
        'device for Office_Queue: usb://Acme/Office-2000\n'
        'printer PLOTTER_Main is disabled since today\n'
        'device for PLOTTER_Main: ipp://printer.local/queue\n',
      );

      expect(commandRunner.commands, contains('lpstat -l -p Office_Queue'));
      expect(commandRunner.commands, contains('lpstat -l -p PLOTTER_Main'));
      expect(devices, hasLength(2));
      final printer = devices.first;
      expect(printer.name, 'Shared office printer');
      expect(printer.id, 'printer:Office_Queue');
      expect(printer.connection, DeviceConnection.usb);

      final plotter = devices.last;
      expect(plotter.name, 'PLOTTER_Main');
      expect(plotter.type, DeviceType.plotter);
      expect(plotter.status, DeviceStatus.inactive);
      expect(plotter.connection, DeviceConnection.network);
    },
  );

  test(
    'does not query CUPS details when no printer queues are listed',
    () async {
      final commandRunner = FakeCommandRunner(const {});
      final discovery = CupsPrinterDiscovery(commandRunner);

      final devices = await discovery.discover('No printers configured\n');

      expect(devices, isEmpty);
      expect(commandRunner.commands, isEmpty);
    },
  );
}
