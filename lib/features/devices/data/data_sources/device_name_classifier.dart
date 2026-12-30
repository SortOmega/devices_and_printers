import '../../domain/models/device.dart';

class DeviceNameClassifier {
  const DeviceNameClassifier();

  DeviceType? classify(String name) {
    final normalizedName = name.toLowerCase();
    if (_containsAny(normalizedName, [
      'speaker',
      'parlante',
      'soundbar',
      'loudspeaker',
      'homepod',
    ])) {
      return DeviceType.speaker;
    }
    if (_containsAny(normalizedName, [
      'playstation',
      'ps5',
      'ps4',
      'xbox',
      'nintendo',
      'switch',
      'steam deck',
      'game console',
      'gaming console',
      'gamepad',
      'joystick',
    ])) {
      return DeviceType.gameConsole;
    }
    if (_containsAny(normalizedName, ['plotter', 'plot'])) {
      return DeviceType.plotter;
    }
    if (_containsAny(normalizedName, ['printer', 'print'])) {
      return DeviceType.printer;
    }
    if (_containsAny(normalizedName, ['monitor', 'display', 'screen'])) {
      return DeviceType.monitor;
    }
    if (_containsAny(normalizedName, [
      'headset',
      'headphone',
      'earbud',
      'auricular',
    ])) {
      return DeviceType.headset;
    }
    if (_containsAny(normalizedName, ['microphone', 'mic'])) {
      return DeviceType.microphone;
    }
    if (_containsAny(normalizedName, ['mouse', 'raton', 'ratón'])) {
      return DeviceType.mouse;
    }
    if (_containsAny(normalizedName, ['keyboard', 'teclado'])) {
      return DeviceType.keyboard;
    }
    if (_containsAny(normalizedName, ['camera', 'webcam'])) {
      return DeviceType.camera;
    }
    if (_containsAny(normalizedName, ['phone', 'mobile', 'galaxy', 'iphone'])) {
      return DeviceType.phone;
    }
    if (_containsAny(normalizedName, ['drive', 'storage', 'disk'])) {
      return DeviceType.storage;
    }
    return null;
  }

  bool _containsAny(String value, List<String> candidates) {
    return candidates.any(value.contains);
  }
}
