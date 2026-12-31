import '../../domain/models/device.dart';
import 'linux_usb_device_parser.dart';
import 'linux_usb_port_discovery.dart';

class LinuxUsbDeviceDiscovery {
  LinuxUsbDeviceDiscovery({LinuxUsbPortDiscovery? portDiscovery})
    : _portDiscovery = portDiscovery ?? LinuxUsbPortDiscovery();

  final LinuxUsbPortDiscovery _portDiscovery;
  final _parser = const LinuxUsbDeviceParser();

  Future<List<Device>> discover(
    String lsusbOutput, {
    required List<Device> printers,
  }) async {
    final devicesByAddress = await _portDiscovery.discover();
    return _parser.parse(lsusbOutput, printers, devicesByAddress);
  }
}
