import '../../domain/models/device.dart';
import 'device_name_classifier.dart';

class LinuxUsbDeviceParser {
  const LinuxUsbDeviceParser();

  final _nameClassifier = const DeviceNameClassifier();

  List<Device> parse(
    String output,
    List<Device> printers,
    Map<String, String> usbPortPaths,
  ) {
    final devices = <Device>[];
    for (final line in output.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final name = trimmed.replaceFirst(
        RegExp(r'^Bus\s+\S+\s+Device\s+\S+:\s+ID\s+\S+\s+\S+\s+'),
        '',
      );
      if (_isUsbInfrastructure(name) || _isBluetoothController(name)) {
        continue;
      }

      final configuredPrinterType = _configuredUsbPrinterType(name, printers);
      final type =
          _nameClassifier.classify(name) ??
          configuredPrinterType ??
          DeviceType.unknown;
      if (type != DeviceType.unknown && configuredPrinterType != null) {
        continue;
      }

      final isIntegratedCamera =
          type == DeviceType.camera && _nameClassifier.isIntegratedCamera(name);
      final address = _usbAddress(trimmed);
      final usbPortPath = address == null ? null : usbPortPaths[address];
      devices.add(
        Device(
          id: 'usb:${trimmed.hashCode}',
          name: name,
          type: type,
          connection: isIntegratedCamera
              ? DeviceConnection.integrated
              : DeviceConnection.usb,
          status: DeviceStatus.active,
          details: trimmed,
          vendor: _usbVendor(trimmed),
          connectionPort: usbPortPath ?? _usbLocation(trimmed),
          additionalDetails: {'usbPortPath': ?usbPortPath},
        ),
      );
    }
    return devices;
  }

  DeviceType? _configuredUsbPrinterType(String usbName, List<Device> printers) {
    final normalizedUsbName = usbName.toLowerCase();
    for (final printer in printers) {
      if (printer.connection != DeviceConnection.usb ||
          printer.details == null) {
        continue;
      }
      final uriTokens = printer.details!
          .replaceFirst(RegExp(r'^usb://'), '')
          .split(RegExp(r'[/?:=&\s]+'))
          .where((token) => token.length >= 3)
          .map((token) => token.toLowerCase());
      if (uriTokens.any(normalizedUsbName.contains)) {
        return printer.name.toLowerCase().contains('plot')
            ? DeviceType.plotter
            : DeviceType.printer;
      }
    }

    return null;
  }

  bool _isUsbInfrastructure(String name) {
    final normalizedName = name.toLowerCase();
    return _containsAny(normalizedName, [
      'hub',
      'root hub',
      'host controller',
      'linux foundation',
      'xhci',
      'ehci',
      'ohci',
      'uhci',
    ]);
  }

  bool _isBluetoothController(String name) {
    final normalizedName = name.toLowerCase();
    return _containsAny(normalizedName, [
      'bluetooth adapter',
      'bluetooth controller',
      'bluetooth radio',
      'wireless bluetooth',
      'ax201 bluetooth',
      'intel bluetooth',
      'realtek bluetooth',
      'broadcom bluetooth',
      'mediatek bluetooth',
      'qualcomm bluetooth',
    ]);
  }

  bool _containsAny(String value, List<String> candidates) {
    return candidates.any(value.contains);
  }

  String? _usbVendor(String line) {
    final match = RegExp(r'\bID\s+\S+\s+(.+)$').firstMatch(line);
    final name = match?.group(1)?.trim();
    if (name == null || name.isEmpty) return null;
    return name.split(RegExp(r'\s+')).first;
  }

  String? _usbLocation(String line) {
    final match = RegExp(r'^(Bus\s+\S+\s+Device\s+\S+:?)').firstMatch(line);
    return match?.group(1)?.replaceAll(':', '');
  }

  String? _usbAddress(String line) {
    final match = RegExp(r'^Bus\s+(\d+)\s+Device\s+(\d+):').firstMatch(line);
    if (match == null) return null;
    return '${int.parse(match.group(1)!)}:${int.parse(match.group(2)!)}';
  }
}
