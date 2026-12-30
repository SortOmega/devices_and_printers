import 'dart:async';

import '../data_sources/system_command_runner.dart';
import '../data_sources/bluetooth_device_parser.dart';
import '../data_sources/cups_printer_parser.dart';
import '../data_sources/device_cache.dart';
import '../data_sources/linux_audio_device_parser.dart';
import '../data_sources/linux_display_discovery.dart';
import '../data_sources/linux_usb_device_parser.dart';
import '../data_sources/linux_usb_port_discovery.dart';
import '../../domain/models/device.dart';
import '../../domain/repositories/device_repository.dart';

typedef _SystemCommandResults = ({
  CommandResult printers,
  CommandResult usbDevices,
  CommandResult bluetoothDevices,
  CommandResult connectedBluetoothDevices,
  CommandResult audioSinks,
  CommandResult audioSources,
  CommandResult displays,
});

class SystemDeviceRepository implements DeviceRepository {
  SystemDeviceRepository({
    SystemCommandRunner? commandRunner,
    LinuxUsbPortDiscovery? usbPortDiscovery,
    this._displayDiscovery,
    this.cache,
  }) : _commandRunner = commandRunner ?? ProcessSystemCommandRunner(),
       _usbPortDiscovery = usbPortDiscovery ?? LinuxUsbPortDiscovery();

  final SystemCommandRunner _commandRunner;
  final _audioDeviceParser = const LinuxAudioDeviceParser();
  final LinuxUsbPortDiscovery _usbPortDiscovery;
  final _cupsPrinterParser = const CupsPrinterParser();
  final _bluetoothParser = const BluetoothDeviceParser();
  final _usbDeviceParser = const LinuxUsbDeviceParser();
  final LinuxDisplayDiscovery? _displayDiscovery;
  final DeviceCache? cache;

  @override
  Future<List<Device>> getDevices() async {
    final results = await _readSystemCommandResults();
    final printerDescriptions = await _getPrinterDescriptions(
      results.printers.stdout,
    );
    final bluetoothInfo = await _getBluetoothInfo(
      results.bluetoothDevices.stdout,
    );
    final discoveredDevices = await _discoverDevices(
      results,
      printerDescriptions,
      bluetoothInfo,
    );
    final devices = _bluetoothParser.mergeEquivalentDevices(discoveredDevices);
    if (cache != null) {
      unawaited(cache!.save(devices));
    }
    return devices;
  }

  Future<_SystemCommandResults> _readSystemCommandResults() async {
    final results = await Future.wait([
      _commandRunner.run('lpstat', ['-p', '-v']),
      _commandRunner.run('lsusb', const []),
      _commandRunner.run('bluetoothctl', ['devices']),
      _commandRunner.run('bluetoothctl', ['devices', 'Connected']),
      _commandRunner.run('pactl', ['list', 'sinks']),
      _commandRunner.run('pactl', ['list', 'sources']),
      _commandRunner.run('xrandr', ['--current', '--query']),
    ]);

    return (
      printers: results[0],
      usbDevices: results[1],
      bluetoothDevices: results[2],
      connectedBluetoothDevices: results[3],
      audioSinks: results[4],
      audioSources: results[5],
      displays: results[6],
    );
  }

  Future<Map<String, String>> _getBluetoothInfo(String output) async {
    final bluetoothAddresses = _bluetoothParser.addresses(output);
    final bluetoothInfoResults = await Future.wait([
      for (final address in bluetoothAddresses)
        _commandRunner.run('bluetoothctl', ['info', address]),
    ]);
    return <String, String>{
      for (var index = 0; index < bluetoothAddresses.length; index++)
        bluetoothAddresses[index]: bluetoothInfoResults[index].stdout,
    };
  }

  Future<List<Device>> _discoverDevices(
    _SystemCommandResults results,
    Map<String, String> printerDescriptions,
    Map<String, String> bluetoothInfo,
  ) async {
    final printers = _cupsPrinterParser.parse(
      results.printers.stdout,
      printerDescriptions,
    );
    final usbPortPaths = await _usbPortDiscovery.discover();
    final displayDiscovery = _displayDiscovery;
    return [
      ...printers,
      ..._usbDeviceParser.parse(
        results.usbDevices.stdout,
        printers,
        usbPortPaths,
      ),
      ..._bluetoothParser.parse(
        results.bluetoothDevices.stdout,
        results.connectedBluetoothDevices.stdout,
        bluetoothInfo,
      ),
      ..._audioDeviceParser.parse(
        results.audioSinks.stdout,
        results.audioSources.stdout,
      ),
      if (displayDiscovery != null)
        ...await displayDiscovery.discover(
          xrandrOutput: results.displays.stdout,
          audioSinksOutput: results.audioSinks.stdout,
        ),
    ];
  }

  Future<Map<String, String>> _getPrinterDescriptions(
    String lpstatOutput,
  ) async {
    final queueNames = lpstatOutput
        .split('\n')
        .map(
          (line) =>
              RegExp(r'^printer\s+(\S+)').firstMatch(line.trim())?.group(1),
        )
        .whereType<String>()
        .toSet();
    if (queueNames.isEmpty) return const {};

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
    return descriptions;
  }
}
