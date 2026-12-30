import 'dart:async';

import '../data_sources/system_command_runner.dart';
import '../data_sources/bluetooth_device_parser.dart';
import '../data_sources/bluetooth_device_discovery.dart';
import '../data_sources/cups_printer_discovery.dart';
import '../data_sources/device_cache.dart';
import '../data_sources/linux_audio_device_discovery.dart';
import '../data_sources/linux_display_discovery.dart';
import '../data_sources/linux_usb_device_discovery.dart';
import '../data_sources/linux_usb_port_discovery.dart';
import '../../domain/models/device.dart';
import '../../domain/repositories/device_repository.dart';

typedef _SystemCommandResults = ({
  CommandResult printers,
  CommandResult usbDevices,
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
  final LinuxUsbPortDiscovery _usbPortDiscovery;
  late final _usbDeviceDiscovery = LinuxUsbDeviceDiscovery(
    portDiscovery: _usbPortDiscovery,
  );
  late final _cupsPrinterDiscovery = CupsPrinterDiscovery(_commandRunner);
  late final _bluetoothDiscovery = BluetoothDeviceDiscovery(_commandRunner);
  late final _audioDeviceDiscovery = LinuxAudioDeviceDiscovery(_commandRunner);
  final _bluetoothParser = const BluetoothDeviceParser();
  final LinuxDisplayDiscovery? _displayDiscovery;
  final DeviceCache? cache;

  @override
  Future<List<Device>> getDevices() async {
    final bluetoothDevicesFuture = _bluetoothDiscovery.discover();
    final audioDiscoveryFuture = _audioDeviceDiscovery.discover();
    final results = await _readSystemCommandResults();
    final bluetoothDevices = await bluetoothDevicesFuture;
    final audioResult = await audioDiscoveryFuture;
    final discoveredDevices = await _discoverDevices(
      results,
      bluetoothDevices,
      audioResult,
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
      _commandRunner.run('xrandr', ['--current', '--query']),
    ]);

    return (printers: results[0], usbDevices: results[1], displays: results[2]);
  }

  Future<List<Device>> _discoverDevices(
    _SystemCommandResults results,
    List<Device> bluetoothDevices,
    LinuxAudioDiscoveryResult audioResult,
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
      ...audioResult.devices,
      if (displayDiscovery != null)
        ...await displayDiscovery.discover(
          xrandrOutput: results.displays.stdout,
          audioSinksOutput: audioResult.sinksOutput,
        ),
    ];
  }
}
