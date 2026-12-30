import '../../domain/models/device.dart';
import 'linux_display_edid_parser.dart';
import 'linux_display_mode_parser.dart';

class LinuxDisplayDeviceFactory {
  const LinuxDisplayDeviceFactory();

  Device create({
    required String connectorName,
    required LinuxDisplayEdidInfo edidInfo,
    required List<String> supportedModes,
    required LinuxDisplayModeInfo modeInfo,
  }) {
    final model = edidInfo.modelName;
    final type = _displayType(model);
    final connection = _displayConnection(connectorName);
    final name = model?.isNotEmpty == true ? model! : connectorName;
    final details = <String, String>{
      'displayConnector': connectorName,
      if (edidInfo.manufacturer != null)
        'displayManufacturer': edidInfo.manufacturer!,
      if (model != null && model.isNotEmpty) 'displayModel': model,
      if (modeInfo.resolution != null)
        'displayResolution': modeInfo.resolution!,
      if (modeInfo.refreshRate != null)
        'displayRefreshRate': modeInfo.refreshRate!,
      if (supportedModes.isNotEmpty)
        'displaySupportedResolutions': supportedModes.join(', '),
      if (modeInfo.physicalSize != null)
        'displayPhysicalSize': modeInfo.physicalSize!,
      if (edidInfo.productCode != null)
        'displayProductCode': edidInfo.productCode!,
      if (edidInfo.serialNumber != null)
        'displaySerialNumber': edidInfo.serialNumber!,
    };
    final videoComponent = DeviceComponent(
      id: 'display:$connectorName:video',
      name: name,
      type: type,
      connection: connection,
      status: DeviceStatus.active,
      details: 'EDID video display',
      connectionPort: connectorName,
      additionalDetails: details,
    );
    return Device(
      id: 'display:$connectorName',
      name: name,
      type: type,
      connection: connection,
      status: DeviceStatus.active,
      details: connectorName,
      vendor: edidInfo.manufacturer,
      connectionPort: connectorName,
      additionalDetails: details,
      components: [videoComponent],
    );
  }

  DeviceConnection _displayConnection(String connectorName) {
    if (RegExp(
      r'^(eDP|LVDS|DSI)(?:-|$)',
      caseSensitive: false,
    ).hasMatch(connectorName)) {
      return DeviceConnection.integrated;
    }
    if (RegExp(r'^HDMI(?:-|$)', caseSensitive: false).hasMatch(connectorName)) {
      return DeviceConnection.hdmi;
    }
    if (RegExp(
      r'^(DP|DisplayPort)(?:-|$)',
      caseSensitive: false,
    ).hasMatch(connectorName)) {
      return DeviceConnection.displayPort;
    }
    return DeviceConnection.unknown;
  }

  DeviceType _displayType(String? modelName) {
    final name = modelName?.toLowerCase() ?? '';
    if (RegExp(
      r'\b(smart\s*tv|google\s*tv|android\s*tv|webos|tizen|fire\s*tv|roku\s*tv)\b',
    ).hasMatch(name)) {
      return DeviceType.smartTv;
    }
    if (RegExp(r'\b(tv|hdtv|bravia|regza|aquos|viera)\b').hasMatch(name)) {
      return DeviceType.television;
    }
    return DeviceType.monitor;
  }
}
