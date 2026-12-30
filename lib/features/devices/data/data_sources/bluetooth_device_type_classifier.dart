import '../../domain/models/device.dart';

class BluetoothDeviceTypeClassifier {
  const BluetoothDeviceTypeClassifier();

  DeviceType? classify(String name, String? iconName) {
    final normalizedIcon = iconName?.toLowerCase() ?? '';
    final normalizedName = name.toLowerCase();
    if (normalizedIcon.contains('gaming') ||
        normalizedIcon.contains('joystick') ||
        normalizedIcon.contains('gamepad') ||
        _containsAny(normalizedName, [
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
        _containsAny(normalizedName, [
          'headset',
          'headphone',
          'earbud',
          'auricular',
        ])) {
      return DeviceType.headset;
    }
    if (normalizedIcon.contains('microphone') ||
        _containsAny(normalizedName, ['microphone', ' microphone '])) {
      return DeviceType.microphone;
    }
    if (normalizedIcon.contains('speaker') ||
        normalizedIcon.contains('audio-card') ||
        _containsAny(normalizedName, [
          'speaker',
          'parlante',
          'soundbar',
          'loudspeaker',
        ])) {
      return DeviceType.speaker;
    }
    if (normalizedIcon.contains('keyboard')) return DeviceType.keyboard;
    if (normalizedIcon.contains('mouse')) return DeviceType.mouse;
    if (normalizedIcon.contains('camera')) return DeviceType.camera;
    if (normalizedIcon.contains('phone')) return DeviceType.phone;
    return null;
  }

  bool _containsAny(String value, List<String> candidates) {
    return candidates.any(value.contains);
  }
}
