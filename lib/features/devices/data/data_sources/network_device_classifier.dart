import '../../domain/models/device.dart';

enum NetworkDeviceConfidence { high, medium, low }

class NetworkDeviceClassification {
  const NetworkDeviceClassification({
    required this.type,
    required this.confidence,
  });

  final DeviceType type;
  final NetworkDeviceConfidence confidence;
}

NetworkDeviceClassification classifyNetworkDevice({
  required String identity,
  required List<int> openPorts,
  required String? gateway,
  required String host,
}) {
  final normalizedIdentity = identity.toLowerCase();
  final hasPrintingService = openPorts.any(
    (port) => port == 631 || port == 9100 || port == 515,
  );
  final looksLikeRouter =
      host == gateway || _containsRouterSignal(normalizedIdentity);
  final type = hasPrintingService
      ? (normalizedIdentity.contains('plot') ||
                normalizedIdentity.contains('ejet')
            ? DeviceType.plotter
            : DeviceType.printer)
      : looksLikeRouter
      ? DeviceType.router
      : DeviceType.networkDevice;
  final confidence = hasPrintingService || host == gateway
      ? NetworkDeviceConfidence.high
      : looksLikeRouter
      ? NetworkDeviceConfidence.medium
      : NetworkDeviceConfidence.low;
  return NetworkDeviceClassification(type: type, confidence: confidence);
}

bool _containsRouterSignal(String identity) {
  return [
    'gateway',
    'router',
    'repeater',
    'extender',
    'access point',
    'accesspoint',
    'openwrt',
    'mikrotik',
    'tp-link',
    'tplink',
    'netgear',
    'ubiquiti',
    'asus',
    'd-link',
    'dlink',
  ].any(identity.contains);
}
