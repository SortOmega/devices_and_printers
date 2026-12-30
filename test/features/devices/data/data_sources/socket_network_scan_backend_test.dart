import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/socket_network_scan_backend.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/system_command_runner.dart';

void main() {
  test(
    'reads the default gateway through the injected command runner',
    () async {
      final commandRunner = FakeSystemCommandRunner(
        const CommandResult(
          stdout: 'default via 192.168.1.1 dev eth0',
          stderr: '',
          exitCode: 0,
        ),
      );
      final backend = NetworkScanBackend.socket(commandRunner: commandRunner);

      final gateway = await backend.defaultGateway();

      expect(gateway, '192.168.1.1');
      expect(commandRunner.command, 'ip');
      expect(commandRunner.arguments, ['route', 'show', 'default']);
    },
  );

  test('returns no gateway when the route command fails', () async {
    final backend = NetworkScanBackend.socket(
      commandRunner: FakeSystemCommandRunner(
        const CommandResult(stdout: '', stderr: 'unavailable', exitCode: 1),
      ),
    );

    expect(await backend.defaultGateway(), isNull);
  });

  test(
    'an empty port list returns the host without performing name lookup',
    () async {
      final backend = NetworkScanBackend.socket(
        commandRunner: FakeSystemCommandRunner(
          const CommandResult(stdout: '', stderr: '', exitCode: 0),
        ),
      );

      final observation = await backend.inspectHost(
        '192.168.1.20',
        ports: const [],
        timeout: const Duration(milliseconds: 100),
      );

      expect(observation.name, '192.168.1.20');
      expect(observation.openPorts, isEmpty);
    },
  );
}

class FakeSystemCommandRunner implements SystemCommandRunner {
  FakeSystemCommandRunner(this.result);

  final CommandResult result;
  String? command;
  List<String>? arguments;

  @override
  Future<CommandResult> run(String command, List<String> arguments) async {
    this.command = command;
    this.arguments = arguments;
    return result;
  }
}
