import 'dart:async';

import '../data_sources/device_cache.dart';
import '../data_sources/linux_system_device_discovery.dart';
import '../data_sources/linux_display_discovery.dart';
import '../data_sources/linux_usb_port_discovery.dart';
import '../data_sources/system_command_runner.dart';
import '../../domain/models/device.dart';
import '../../domain/repositories/device_repository.dart';

class SystemDeviceRepository implements DeviceRepository {
  SystemDeviceRepository({
    SystemCommandRunner? commandRunner,
    LinuxUsbPortDiscovery? usbPortDiscovery,
    LinuxDisplayDiscovery? displayDiscovery,
    this.cache,
  }) : _discovery = LinuxSystemDeviceDiscovery(
         commandRunner: commandRunner,
         usbPortDiscovery: usbPortDiscovery,
         displayDiscovery: displayDiscovery,
       );

  final LinuxSystemDeviceDiscovery _discovery;
  final DeviceCache? cache;

  @override
  Future<List<Device>> getDevices() async {
    final devices = await _discovery.discover();
    if (cache != null) {
      unawaited(cache!.save(devices));
    }
    return devices;
  }
}
