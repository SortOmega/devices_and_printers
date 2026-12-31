import 'package:flutter/material.dart';

import '../../../../../l10n/generated/app_localizations.dart';
import '../../../domain/models/device.dart';

String labelForType(DeviceType type, AppLocalizations l10n) {
  return switch (type) {
    DeviceType.printer => l10n.printers,
    DeviceType.plotter => l10n.plotters,
    DeviceType.monitor => l10n.monitors,
    DeviceType.television => l10n.televisions,
    DeviceType.smartTv => l10n.smartTvs,
    DeviceType.headset => l10n.headsets,
    DeviceType.microphone => l10n.microphones,
    DeviceType.mouse => l10n.mice,
    DeviceType.keyboard => l10n.keyboards,
    DeviceType.phone => l10n.phones,
    DeviceType.camera => l10n.cameras,
    DeviceType.storage => l10n.storage,
    DeviceType.speaker => l10n.speakers,
    DeviceType.gameConsole => l10n.gameConsoles,
    DeviceType.unknown => l10n.unknownDevices,
    DeviceType.bluetooth => l10n.bluetoothDevices,
    DeviceType.router => l10n.routers,
    DeviceType.networkDevice => l10n.networkDevices,
  };
}

IconData iconForDevice(Device device) {
  return switch (device.type) {
    DeviceType.printer || DeviceType.plotter => Icons.print,
    DeviceType.monitor => Icons.monitor,
    DeviceType.television || DeviceType.smartTv => Icons.tv,
    DeviceType.headset => Icons.headset,
    DeviceType.microphone => Icons.mic,
    DeviceType.mouse => Icons.mouse,
    DeviceType.keyboard => Icons.keyboard,
    DeviceType.phone => Icons.smartphone,
    DeviceType.camera => Icons.camera_alt,
    DeviceType.storage => Icons.storage,
    DeviceType.speaker => Icons.speaker,
    DeviceType.gameConsole => Icons.sports_esports,
    DeviceType.unknown => Icons.device_unknown,
    DeviceType.bluetooth => Icons.bluetooth,
    DeviceType.router => Icons.router,
    DeviceType.networkDevice => Icons.device_hub,
  };
}

String connectionLabel(DeviceConnection connection, AppLocalizations l10n) {
  return switch (connection) {
    DeviceConnection.usb => l10n.usb,
    DeviceConnection.bluetooth => l10n.bluetooth,
    DeviceConnection.audioJack => l10n.audioJack,
    DeviceConnection.hdmi => l10n.hdmi,
    DeviceConnection.displayPort => l10n.displayPort,
    DeviceConnection.integrated => l10n.integrated,
    DeviceConnection.network => l10n.network,
    DeviceConnection.local => l10n.local,
    DeviceConnection.unknown => l10n.unknownConnection,
  };
}

String detailLabel(String key, AppLocalizations l10n) {
  return switch (key) {
    'displayConnector' => l10n.displayConnector,
    'displayManufacturer' => l10n.displayManufacturer,
    'displayModel' => l10n.displayModel,
    'displayResolution' => l10n.displayResolution,
    'displayRefreshRate' => l10n.displayRefreshRate,
    'displaySupportedResolutions' => l10n.displaySupportedResolutions,
    'displayPhysicalSize' => l10n.displayPhysicalSize,
    'displayProductCode' => l10n.displayProductCode,
    'displaySerialNumber' => l10n.displaySerialNumber,
    'audioSampleSpecification' => l10n.audioSampleSpecification,
    'audioChannelMap' => l10n.audioChannelMap,
    'audioSinkState' => l10n.audioSinkState,
    'usbPortPath' => l10n.usbPortPath,
    'usbVendorId' => l10n.usbVendorId,
    'usbProductId' => l10n.usbProductId,
    'usbManufacturer' => l10n.usbManufacturer,
    'usbProduct' => l10n.usbProduct,
    'usbSerialNumber' => l10n.usbSerialNumber,
    'usbDeviceClass' => l10n.usbDeviceClass,
    'usbDeviceSubClass' => l10n.usbDeviceSubClass,
    'usbDeviceProtocol' => l10n.usbDeviceProtocol,
    'usbSpeed' => l10n.usbSpeed,
    'usbVersion' => l10n.usbVersion,
    'usbLsusbId' => l10n.usbHardwareId,
    'bluetoothAddress' => l10n.bluetoothAddress,
    'bluetoothIcon' => l10n.bluetoothIcon,
    'bluetoothClass' => l10n.bluetoothClass,
    'bluetoothName' => l10n.bluetoothName,
    'bluetoothAlias' => l10n.bluetoothAlias,
    'bluetoothModalias' => l10n.bluetoothModalias,
    'bluetoothAppearance' => l10n.bluetoothAppearance,
    'bluetoothSerialNumber' => l10n.bluetoothSerialNumber,
    'bluetoothVendorId' => l10n.bluetoothVendorId,
    'bluetoothProductId' => l10n.bluetoothProductId,
    'bluetoothManufacturerData' => l10n.bluetoothManufacturerData,
    'bluetoothServiceData' => l10n.bluetoothServiceData,
    'bluetoothUuids' => l10n.bluetoothUuids,
    _ => key,
  };
}

String statusLabel(DeviceStatus status, AppLocalizations l10n) {
  return switch (status) {
    DeviceStatus.active => l10n.active,
    DeviceStatus.inactive => l10n.inactive,
    DeviceStatus.disconnected => l10n.disconnected,
  };
}
