import '../../domain/models/device.dart';
import 'bluetooth_device_type_classifier.dart';
import 'device_name_classifier.dart';

class BluetoothDeviceParser {
  const BluetoothDeviceParser();

  final _nameClassifier = const DeviceNameClassifier();
  final _bluetoothTypeClassifier = const BluetoothDeviceTypeClassifier();

  List<String> addresses(String output) {
    return output
        .split('\n')
        .where((line) => line.trim().startsWith('Device '))
        .map((line) => line.trim().split(RegExp(r'\s+')))
        .where((parts) => parts.length > 1)
        .map((parts) => parts[1])
        .toSet()
        .toList();
  }

  List<Device> parse(
    String output,
    String connectedOutput,
    Map<String, String> infoByAddress,
  ) {
    final connectedIds = connectedOutput
        .split('\n')
        .where((line) => line.trim().startsWith('Device '))
        .map((line) => line.trim().split(RegExp(r'\s+'))[1])
        .toSet();

    return output
        .split('\n')
        .where((line) => line.trim().startsWith('Device '))
        .map((line) {
          final parts = line.trim().split(RegExp(r'\s+'));
          final id = parts.length > 1 ? parts[1] : line.hashCode.toString();
          final name = parts.length > 2 ? parts.sublist(2).join(' ') : id;
          final info = infoByAddress[id] ?? '';
          final infoName = _bluetoothInfoField(info, 'Name');
          final iconName = _bluetoothInfoField(info, 'Icon');
          final deviceClass = _bluetoothInfoField(info, 'Class');
          final displayName = infoName ?? name;
          final type =
              _bluetoothTypeClassifier.classify(displayName, iconName) ??
              _nameClassifier.classify(displayName) ??
              DeviceType.unknown;
          return Device(
            id: 'bluetooth:$id',
            name: displayName,
            type: type,
            connection: DeviceConnection.bluetooth,
            status: connectedIds.contains(id)
                ? DeviceStatus.active
                : DeviceStatus.disconnected,
            details: id,
            connectionPort: id,
            additionalDetails: {
              'bluetoothAddress': id,
              'bluetoothIcon': ?iconName,
              'bluetoothClass': ?deviceClass,
            },
          );
        })
        .toList();
  }

  String? _bluetoothInfoField(String info, String field) {
    final match = RegExp(
      '^\\s*$field:\\s*(.+)\$',
      multiLine: true,
      caseSensitive: false,
    ).firstMatch(info);
    return match?.group(1)?.trim();
  }
}
