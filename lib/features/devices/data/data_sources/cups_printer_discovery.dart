import '../../domain/models/device.dart';
import 'cups_printer_parser.dart';
import 'system_command_runner.dart';

class CupsPrinterDiscovery {
  CupsPrinterDiscovery(this._commandRunner);

  final SystemCommandRunner _commandRunner;
  final _parser = const CupsPrinterParser();

  Future<List<Device>> discover(String lpstatOutput) async {
    final queueNames = lpstatOutput
        .split('\n')
        .map(
          (line) =>
              RegExp(r'^printer\s+(\S+)').firstMatch(line.trim())?.group(1),
        )
        .whereType<String>()
        .toSet();
    if (queueNames.isEmpty) return const [];

    final statusResults = await Future.wait([
      for (final queueName in queueNames)
        _commandRunner.run('lpstat', ['-l', '-p', queueName]),
    ]);
    final descriptions = <String, String>{};
    for (var index = 0; index < queueNames.length; index++) {
      final queueName = queueNames.elementAt(index);
      final descriptionMatch = RegExp(
        r'^\s*Description:\s*(.*)$',
        multiLine: true,
        caseSensitive: false,
      ).firstMatch(statusResults[index].stdout);
      final description = descriptionMatch?.group(1)?.trim();
      if (description != null && description.isNotEmpty) {
        descriptions[queueName] = description;
      }
    }

    return _parser.parse(lpstatOutput, descriptions);
  }
}
