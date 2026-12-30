import 'dart:async';

import '../data_sources/system_command_runner.dart';
import '../data_sources/bluetooth_device_parser.dart';
import '../data_sources/bluetooth_device_discovery.dart';
import '../data_sources/cups_printer_discovery.dart';
import '../data_sources/device_cache.dart';
import '../data_sources/linux_audio_device_parser.dart';
import '../data_sources/linux_display_discovery.dart';
import '../data_sources/linux_usb_device_discovery.dart';
import '../data_sources/linux_usb_port_discovery.dart';
import '../../domain/models/device.dart';
import '../../domain/repositories/device_repository.dart';

typedef _SystemCommandResults = ({
  CommandResult printers,
  CommandResult usbDevices,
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
  late final _usbDeviceDiscovery = LinuxUsbDeviceDiscovery(
    portDiscovery: _usbPortDiscovery,
  );
  late final _cupsPrinterDiscovery = CupsPrinterDiscovery(_commandRunner);
  late final _bluetoothDiscovery = BluetoothDeviceDiscovery(_commandRunner);
  final _bluetoothParser = const BluetoothDeviceParser();
  final LinuxDisplayDiscovery? _displayDiscovery;
  final DeviceCache? cache;

  @override
  Future<List<Device>> getDevices() async {
    final bluetoothDevicesFuture = _bluetoothDiscovery.discover();
    final results = await _readSystemCommandResults();
    final bluetoothDevices = await bluetoothDevicesFuture;
    final discoveredDevices = await _discoverDevices(results, bluetoothDevices);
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
      _commandRunner.run('pactl', ['list', 'sinks']),
      _commandRunner.run('pactl', ['list', 'sources']),
      _commandRunner.run('xrandr', ['--current', '--query']),
    ]);

    return (
      printers: results[0],
      usbDevices: results[1],
      audioSinks: results[2],
      audioSources: results[3],
      displays: results[4],
    );
  }

  Future<List<Device>> _discoverDevices(
    _SystemCommandResults results,
    List<Device> bluetoothDevices,
  ) async {
    final printers = await _cupsPrinterDiscovery.discover(
      results.printers.stdout,
    );
    final usbDevices = await _usbDeviceDiscovery.discover(
      results.usbDevices.stdout,
      printers: printers,
    );
    final displayDiscovery = _displayDiscovery;
    return [
      ...printers,
      ...usbDevices,
      ...bluetoothDevices,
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
}
