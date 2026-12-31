// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Devices and Printers';

  @override
  String get viewDevices => 'View Devices';

  @override
  String get about => 'About';

  @override
  String get sortLabel => 'Sort:';

  @override
  String get sortName => 'Name';

  @override
  String get sortStatus => 'Status';

  @override
  String get sortConnection => 'Connection';

  @override
  String get groupLabel => 'Group:';

  @override
  String get groupType => 'Type';

  @override
  String get groupStatus => 'Status';

  @override
  String get groupConnection => 'Connection';

  @override
  String get groupDefault => 'Default';

  @override
  String get windowsDevices => 'Devices';

  @override
  String get windowsPrinters => 'Printers and plotters';

  @override
  String get windowsUnknown => 'Unknown devices';

  @override
  String get addDevice => 'Add Device';

  @override
  String get addPrinter => 'Add Printer';

  @override
  String get refreshDevices => 'Refresh devices';

  @override
  String get close => 'Close';

  @override
  String get tryAgain => 'Try again';

  @override
  String get unableToLoadDevices => 'Unable to load devices';

  @override
  String unableToQuerySystemDevices(Object error) {
    return 'Unable to query system devices: $error';
  }

  @override
  String get noConnectedDevices =>
      'No connected devices or printers were found.';

  @override
  String knownDevices(int count) {
    return '$count known devices';
  }

  @override
  String addItemUnavailable(Object item) {
    return '$item will be available when system configuration integration is added.';
  }

  @override
  String get aboutDescription =>
      'A centralized Linux view for discovering and managing connected devices and printers.';

  @override
  String get aboutDevelopedBy => 'Developed by SortOmega';

  @override
  String get aboutProjectRepository => 'Project repository';

  @override
  String get aboutViewRepository => 'Open repository';

  @override
  String get aboutLicense => 'License';

  @override
  String get aboutLicenseGpl2 => 'GNU General Public License v2.0';

  @override
  String get aboutViewLicense => 'View GPL-2.0 license';

  @override
  String get language => 'Language';

  @override
  String get settings => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get themeCupertino => 'Cupertino';

  @override
  String get themeMaterial => 'Material';

  @override
  String get themeFluent => 'Fluent';

  @override
  String get colorMode => 'Color mode';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get systemDefault => 'System default';

  @override
  String get interfaceSize => 'Interface size';

  @override
  String get interfaceSizeLarge => 'Large';

  @override
  String get interfaceSizeNormal => 'Normal';

  @override
  String get interfaceSizeCompact => 'Compact';

  @override
  String get systemLanguage => 'System language';

  @override
  String get english => 'English';

  @override
  String get spanish => 'Spanish';

  @override
  String get printers => 'Printers';

  @override
  String get plotters => 'Plotters';

  @override
  String get monitors => 'Monitors';

  @override
  String get televisions => 'Televisions';

  @override
  String get smartTvs => 'Smart TVs';

  @override
  String get headsets => 'Headsets';

  @override
  String get microphones => 'Microphones';

  @override
  String get mice => 'Mice';

  @override
  String get keyboards => 'Keyboards';

  @override
  String get phones => 'Phones';

  @override
  String get cameras => 'Cameras';

  @override
  String get storage => 'Storage';

  @override
  String get speakers => 'Speakers';

  @override
  String get gameConsoles => 'Game consoles';

  @override
  String get unknownDevices => 'Unknown devices';

  @override
  String get bluetoothDevices => 'Bluetooth devices';

  @override
  String get usb => 'USB';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get audioJack => 'Audio jack';

  @override
  String get hdmi => 'HDMI';

  @override
  String get displayPort => 'DisplayPort';

  @override
  String get integrated => 'Integrated';

  @override
  String get network => 'Network';

  @override
  String get local => 'Local';

  @override
  String get unknownConnection => 'Unknown connection';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get deviceInfoTab => 'Info';

  @override
  String get deviceConfigTab => 'Config';

  @override
  String get workInProgress => 'Work in progress';

  @override
  String get deviceId => 'Device ID';

  @override
  String get deviceType => 'Device type';

  @override
  String get deviceStatus => 'Status';

  @override
  String get deviceConnection => 'Connection';

  @override
  String get devicePort => 'Port';

  @override
  String get deviceDetails => 'Details';

  @override
  String get usbPortPath => 'Internal USB port';

  @override
  String get usbVendorId => 'USB vendor ID';

  @override
  String get usbProductId => 'USB product ID';

  @override
  String get usbManufacturer => 'USB manufacturer';

  @override
  String get usbProduct => 'USB product';

  @override
  String get usbSerialNumber => 'USB serial number';

  @override
  String get usbDeviceClass => 'USB device class';

  @override
  String get usbDeviceSubClass => 'USB device subclass';

  @override
  String get usbDeviceProtocol => 'USB device protocol';

  @override
  String get usbSpeed => 'USB speed';

  @override
  String get usbVersion => 'USB version';

  @override
  String get usbHardwareId => 'USB hardware ID';

  @override
  String get bluetoothAddress => 'Bluetooth address';

  @override
  String get bluetoothIcon => 'Bluetooth icon';

  @override
  String get bluetoothClass => 'Bluetooth class';

  @override
  String get bluetoothName => 'Bluetooth name';

  @override
  String get bluetoothAlias => 'Bluetooth alias';

  @override
  String get bluetoothModalias => 'Bluetooth modalias';

  @override
  String get bluetoothAppearance => 'Bluetooth appearance';

  @override
  String get bluetoothSerialNumber => 'Bluetooth serial number';

  @override
  String get bluetoothVendorId => 'Bluetooth vendor ID';

  @override
  String get bluetoothProductId => 'Bluetooth product ID';

  @override
  String get bluetoothManufacturerData => 'Bluetooth manufacturer data';

  @override
  String get bluetoothServiceData => 'Bluetooth service data';

  @override
  String get bluetoothUuids => 'Bluetooth service UUIDs';

  @override
  String get deviceVendor => 'Provider';

  @override
  String get deviceComponents => 'Components';

  @override
  String get routers => 'Routers and access points';

  @override
  String get networkDevices => 'Network devices';

  @override
  String get displayConnector => 'Display connector';

  @override
  String get displayManufacturer => 'EDID manufacturer';

  @override
  String get displayModel => 'Display model';

  @override
  String get displayResolution => 'Current resolution';

  @override
  String get displayRefreshRate => 'Refresh rate';

  @override
  String get displaySupportedResolutions => 'Supported resolutions';

  @override
  String get displayPhysicalSize => 'Physical size';

  @override
  String get displayProductCode => 'EDID product code';

  @override
  String get displaySerialNumber => 'EDID serial number';

  @override
  String get audioSampleSpecification => 'Audio sample format';

  @override
  String get audioChannelMap => 'Audio channels';

  @override
  String get audioSinkState => 'Audio output state';

  @override
  String get networkScanInProgress => 'Searching for devices on the network…';

  @override
  String networkScanFailed(Object error) {
    return 'Network search failed: $error';
  }

  @override
  String get refreshNetworkDevices => 'Search network devices';

  @override
  String get cancelNetworkScan => 'Cancel network search';

  @override
  String get networkSettings => 'Network discovery';

  @override
  String get automaticNetworkSearch => 'Search automatically';

  @override
  String get automaticNetworkSearchDescription =>
      'Search for network devices at startup and every minute.';
}
