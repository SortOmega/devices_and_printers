import '../../domain/models/device.dart';
import 'device_name_classifier.dart';

class BluetoothDeviceParser {
  const BluetoothDeviceParser();

  final _nameClassifier = const DeviceNameClassifier();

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
              _bluetoothType(displayName, iconName) ??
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

  DeviceType? _bluetoothType(String name, String? iconName) {
    final normalizedIcon = iconName?.toLowerCase() ?? '';
    if (normalizedIcon.contains('gaming') ||
        normalizedIcon.contains('joystick') ||
        normalizedIcon.contains('gamepad') ||
        _containsAny(name.toLowerCase(), [
          'gamepad',
          'joystick',
          'dualsense',
          'dual sense',
          'xbox',
          'playstation',
        ])) {
      return DeviceType.gameConsole;
    }
    if (normalizedIcon.contains('headset') ||
        normalizedIcon.contains('headphone') ||
        _containsAny(name.toLowerCase(), [
          'headset',
          'headphone',
          'earbud',
          'auricular',
        ])) {
      return DeviceType.headset;
    }
    if (normalizedIcon.contains('microphone') ||
        _containsAny(name.toLowerCase(), ['microphone', ' microphone '])) {
      return DeviceType.microphone;
    }
    if (normalizedIcon.contains('speaker') ||
        normalizedIcon.contains('audio-card') ||
        _containsAny(name.toLowerCase(), [
          'speaker',
          'parlante',
          'soundbar',
          'loudspeaker',
        ])) {
      return DeviceType.speaker;
    }
    if (normalizedIcon.contains('keyboard')) {
      return DeviceType.keyboard;
    }
    if (normalizedIcon.contains('mouse')) {
      return DeviceType.mouse;
    }
    if (normalizedIcon.contains('camera')) {
      return DeviceType.camera;
    }
    if (normalizedIcon.contains('phone')) {
      return DeviceType.phone;
    }
    return null;
  }

  bool _containsAny(String value, List<String> candidates) {
    return candidates.any(value.contains);
  }
}
