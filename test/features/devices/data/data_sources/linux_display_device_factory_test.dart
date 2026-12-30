import 'package:devices_and_printers/features/devices/data/data_sources/linux_display_device_factory.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/linux_display_edid_parser.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/linux_display_mode_parser.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const factory = LinuxDisplayDeviceFactory();

  test('builds an integrated display with all available technical details', () {
    final device = factory.create(
      connectorName: 'eDP-1',
      edidInfo: const LinuxDisplayEdidInfo(
        manufacturer: 'SAM',
        modelName: 'Built-in Display',
        productCode: '0x1234',
        serialNumber: '12345',
      ),
      supportedModes: const ['1920x1080', '1280x720'],
      modeInfo: const LinuxDisplayModeInfo(
        resolution: '1920x1080',
        refreshRate: '60 Hz',
        physicalSize: '300mm x 170mm',
      ),
    );

    expect(device.id, 'display:eDP-1');
    expect(device.name, 'Built-in Display');
    expect(device.type, DeviceType.monitor);
    expect(device.connection, DeviceConnection.integrated);
    expect(device.status, DeviceStatus.active);
    expect(device.vendor, 'SAM');
    expect(device.connectionPort, 'eDP-1');
    expect(device.additionalDetails['displayModel'], 'Built-in Display');
    expect(device.additionalDetails['displayProductCode'], '0x1234');
    expect(device.additionalDetails['displaySerialNumber'], '12345');
    expect(
      device.additionalDetails['displaySupportedResolutions'],
      '1920x1080, 1280x720',
    );
    expect(device.additionalDetails['displayPhysicalSize'], '300mm x 170mm');
    expect(device.components, hasLength(1));
    expect(device.components.single.id, 'display:eDP-1:video');
    expect(device.components.single.connection, DeviceConnection.integrated);
    expect(device.components.single.connectionPort, 'eDP-1');
  });

  test('classifies displays from model signals and connectors', () {
    final genericHdmiDisplay = factory.create(
      connectorName: 'HDMI-A-1',
      edidInfo: const LinuxDisplayEdidInfo(modelName: 'Generic Display'),
      supportedModes: const [],
      modeInfo: const LinuxDisplayModeInfo(),
    );
    final smartTv = factory.create(
      connectorName: 'DP-1',
      edidInfo: const LinuxDisplayEdidInfo(modelName: 'Google TV'),
      supportedModes: const [],
      modeInfo: const LinuxDisplayModeInfo(),
    );
    final television = factory.create(
      connectorName: 'HDMI-A-2',
      edidInfo: const LinuxDisplayEdidInfo(modelName: 'HDTV'),
      supportedModes: const [],
      modeInfo: const LinuxDisplayModeInfo(),
    );

    expect(genericHdmiDisplay.type, DeviceType.monitor);
    expect(genericHdmiDisplay.connection, DeviceConnection.hdmi);
    expect(smartTv.type, DeviceType.smartTv);
    expect(smartTv.connection, DeviceConnection.displayPort);
    expect(television.type, DeviceType.television);
  });
}
