import 'dart:io';

class LinuxUsbDeviceInfo {
  const LinuxUsbDeviceInfo({
    required this.portPath,
    this.vendorId,
    this.productId,
    this.manufacturer,
    this.product,
    this.serialNumber,
    this.deviceClass,
    this.deviceSubClass,
    this.deviceProtocol,
    this.speed,
    this.version,
  });

  final String portPath;
  final String? vendorId;
  final String? productId;
  final String? manufacturer;
  final String? product;
  final String? serialNumber;
  final String? deviceClass;
  final String? deviceSubClass;
  final String? deviceProtocol;
  final String? speed;
  final String? version;

  Map<String, String> get additionalDetails => {
    'usbPortPath': portPath,
    'usbVendorId': ?vendorId,
    'usbProductId': ?productId,
    'usbManufacturer': ?manufacturer,
    'usbProduct': ?product,
    'usbSerialNumber': ?serialNumber,
    'usbDeviceClass': ?deviceClass,
    'usbDeviceSubClass': ?deviceSubClass,
    'usbDeviceProtocol': ?deviceProtocol,
    'usbSpeed': ?speed,
    'usbVersion': ?version,
  };
}

class LinuxUsbPortDiscovery {
  LinuxUsbPortDiscovery({Directory? devicesDirectory})
    : _devicesDirectory = devicesDirectory ?? Directory('/sys/bus/usb/devices');

  final Directory _devicesDirectory;

  Future<Map<String, LinuxUsbDeviceInfo>> discover() async {
    if (!await _devicesDirectory.exists()) return const {};

    final devicesByAddress = <String, LinuxUsbDeviceInfo>{};
    await for (final entity in _devicesDirectory.list(followLinks: true)) {
      if (entity is! Directory) continue;

      final portPath = entity.path.split(Platform.pathSeparator).last;
      if (!RegExp(r'^\d+-\d+(?:\.\d+)*$').hasMatch(portPath)) continue;

      final busNumber = await _readNumber(File('${entity.path}/busnum'));
      final deviceNumber = await _readNumber(File('${entity.path}/devnum'));
      if (busNumber == null || deviceNumber == null) continue;

      devicesByAddress['$busNumber:$deviceNumber'] = LinuxUsbDeviceInfo(
        portPath: portPath,
        vendorId: await _readValue(File('${entity.path}/idVendor')),
        productId: await _readValue(File('${entity.path}/idProduct')),
        manufacturer: await _readValue(File('${entity.path}/manufacturer')),
        product: await _readValue(File('${entity.path}/product')),
        serialNumber: await _readValue(File('${entity.path}/serial')),
        deviceClass: await _readValue(File('${entity.path}/bDeviceClass')),
        deviceSubClass: await _readValue(
          File('${entity.path}/bDeviceSubClass'),
        ),
        deviceProtocol: await _readValue(
          File('${entity.path}/bDeviceProtocol'),
        ),
        speed: await _readValue(File('${entity.path}/speed')),
        version: await _readValue(File('${entity.path}/version')),
      );
    }
    return devicesByAddress;
  }

  Future<int?> _readNumber(File file) async {
    final value = await _readValue(file);
    return value == null ? null : int.tryParse(value);
  }

  Future<String?> _readValue(File file) async {
    try {
      final value = (await file.readAsString()).trim();
      return value.isEmpty ? null : value;
    } on FileSystemException {
      return null;
    }
  }
}
