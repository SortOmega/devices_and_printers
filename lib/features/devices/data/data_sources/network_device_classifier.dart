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
  if (hasPrintingService) {
    return NetworkDeviceClassification(
      type: _classifyPrintingDevice(normalizedIdentity),
      confidence: NetworkDeviceConfidence.high,
    );
  }
  if (host == gateway) {
    return const NetworkDeviceClassification(
      type: DeviceType.router,
      confidence: NetworkDeviceConfidence.high,
    );
  }
  if (_containsRouterSignal(normalizedIdentity)) {
    return const NetworkDeviceClassification(
      type: DeviceType.router,
      confidence: NetworkDeviceConfidence.medium,
    );
  }
  return const NetworkDeviceClassification(
    type: DeviceType.networkDevice,
    confidence: NetworkDeviceConfidence.low,
  );
}

DeviceType _classifyPrintingDevice(String identity) {
  return identity.contains('plot') || identity.contains('ejet')
      ? DeviceType.plotter
      : DeviceType.printer;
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
