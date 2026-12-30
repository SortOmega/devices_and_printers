import '../../domain/models/device.dart';

class CupsPrinterParser {
  const CupsPrinterParser();

  List<Device> parse(
    String output,
    Map<String, String> configuredDescriptions,
  ) {
    final devices = <Device>[];
    final printerPattern = RegExp(r'^printer\s+(\S+)\s+(.+)$');
    final connectionPattern = RegExp(r'^device for\s+(\S+):\s+(\S+)$');
    final connections = <String, String>{};
    final printers = <String, String>{};

    for (final line in output.split('\n')) {
      final connection = connectionPattern.firstMatch(line.trim());
      if (connection != null) {
        connections[connection.group(1)!] = connection.group(2)!;
        continue;
      }

      final printer = printerPattern.firstMatch(line.trim());
      if (printer != null) {
        final printerName = printer.group(1)!;
        printers[printerName] = printer.group(2)!;
      }
    }

    for (final entry in printers.entries) {
      final queueName = entry.key;
      final statusDescription = entry.value;
      final uri = connections[queueName];
      final configuredDescription = configuredDescriptions[queueName]?.trim();
      final name =
          configuredDescription == null || configuredDescription.isEmpty
          ? queueName
          : configuredDescription;
      devices.add(
        Device(
          id: 'printer:$queueName',
          name: name,
          type:
              queueName.toLowerCase().contains('plot') ||
                  name.toLowerCase().contains('plot')
              ? DeviceType.plotter
              : DeviceType.printer,
          connection: _printerConnection(uri),
          status: statusDescription.contains('disabled')
              ? DeviceStatus.inactive
              : DeviceStatus.active,
          details: uri ?? statusDescription,
          connectionPort: uri == null ? null : _connectionPort(uri),
          vendor: _vendorFromUri(uri),
          additionalDetails: {
            'queueName': queueName,
            if (configuredDescription != null &&
                configuredDescription.isNotEmpty)
              'description': configuredDescription,
          },
        ),
      );
    }
    return devices;
  }

  DeviceConnection _printerConnection(String? uri) {
    if (uri == null) return DeviceConnection.unknown;
    if (uri.startsWith('usb:')) return DeviceConnection.usb;
    if (uri.startsWith('ipp:') || uri.startsWith('http:')) {
      return DeviceConnection.network;
    }
    return DeviceConnection.local;
  }

  String? _connectionPort(String uri) {
    final scheme = uri.split(':').first;
    return scheme.isEmpty ? null : scheme.toUpperCase();
  }

  String? _vendorFromUri(String? uri) {
    if (uri == null) return null;
    final value = uri.replaceFirst(RegExp(r'^[a-z]+://'), '');
    final vendor = value.split(RegExp(r'[/?:]')).first.trim();
    return vendor.isEmpty ? null : vendor;
  }
}
