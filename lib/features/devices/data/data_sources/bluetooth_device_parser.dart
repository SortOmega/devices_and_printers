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
          final alias = _bluetoothInfoField(info, 'Alias');
          final iconName = _bluetoothInfoField(info, 'Icon');
          final deviceClass = _bluetoothInfoField(info, 'Class');
          final modalias = _bluetoothInfoField(info, 'Modalias');
          final appearance = _bluetoothInfoField(info, 'Appearance');
          final serialNumber =
              _bluetoothInfoField(info, 'SerialNumber') ??
              _bluetoothInfoField(info, 'Serial');
          final modaliasIds = RegExp(
            r'(?:usb:|bluetooth:)?v([0-9a-f]{4})p([0-9a-f]{4})',
            caseSensitive: false,
          ).firstMatch(modalias ?? '');
          final manufacturerData = _bluetoothInfoField(
            info,
            'ManufacturerData',
          );
          final serviceData = _bluetoothInfoField(info, 'ServiceData');
          final uuids = RegExp(
            r'^\s*UUID:\s*(.+)$',
            multiLine: true,
            caseSensitive: false,
          ).allMatches(info).map((match) => match.group(1)!.trim()).join('; ');
          final displayName = alias ?? infoName ?? name;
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
            details: info.trim().isEmpty ? id : info.trim(),
            connectionPort: id,
            additionalDetails: {
              'bluetoothAddress': id,
              'bluetoothName': ?infoName,
              'bluetoothIcon': ?iconName,
              'bluetoothClass': ?deviceClass,
              'bluetoothAlias': ?alias,
              'bluetoothModalias': ?modalias,
              'bluetoothAppearance': ?appearance,
              'bluetoothSerialNumber': ?serialNumber,
              'bluetoothVendorId': ?modaliasIds?.group(1)?.toLowerCase(),
              'bluetoothProductId': ?modaliasIds?.group(2)?.toLowerCase(),
              'bluetoothManufacturerData': ?manufacturerData,
              'bluetoothServiceData': ?serviceData,
              'bluetoothUuids': ?(uuids.isEmpty ? null : uuids),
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
