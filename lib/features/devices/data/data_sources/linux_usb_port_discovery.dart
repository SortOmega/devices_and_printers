import 'dart:io';

class LinuxUsbPortDiscovery {
  LinuxUsbPortDiscovery({Directory? devicesDirectory})
    : _devicesDirectory = devicesDirectory ?? Directory('/sys/bus/usb/devices');

  final Directory _devicesDirectory;

  Future<Map<String, String>> discover() async {
    if (!await _devicesDirectory.exists()) return const {};

    final portPaths = <String, String>{};
    await for (final entity in _devicesDirectory.list(followLinks: true)) {
      if (entity is! Directory) continue;

      final portPath = entity.path.split(Platform.pathSeparator).last;
      if (!RegExp(r'^\d+-\d+(?:\.\d+)*$').hasMatch(portPath)) continue;

      final busNumber = await _readNumber(File('${entity.path}/busnum'));
      final deviceNumber = await _readNumber(File('${entity.path}/devnum'));
      if (busNumber == null || deviceNumber == null) continue;

      portPaths['$busNumber:$deviceNumber'] = portPath;
    }
    return portPaths;
  }

  Future<int?> _readNumber(File file) async {
    try {
      return int.tryParse((await file.readAsString()).trim());
    } on FileSystemException {
      return null;
    }
  }
}
