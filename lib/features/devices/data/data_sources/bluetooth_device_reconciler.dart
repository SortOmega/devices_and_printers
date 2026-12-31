import '../../domain/models/device.dart';

class BluetoothDeviceReconciler {
  const BluetoothDeviceReconciler();

  List<Device> mergeEquivalentDevices(List<Device> devices) {
    final merged = <Device>[];
    final consumedIds = <int>{};

    for (
      var bluetoothIndex = 0;
      bluetoothIndex < devices.length;
      bluetoothIndex++
    ) {
      final bluetoothDevice = devices[bluetoothIndex];
      if (bluetoothDevice.connection != DeviceConnection.bluetooth ||
          consumedIds.contains(bluetoothIndex)) {
        continue;
      }

      final candidateIndex = _matchingLocalDeviceIndex(
        devices,
        bluetoothDevice,
        bluetoothIndex,
        consumedIds,
      );
      if (candidateIndex == null) continue;

      consumedIds
        ..add(bluetoothIndex)
        ..add(candidateIndex);
      merged.add(
        _mergeBluetoothWithCandidate(bluetoothDevice, devices[candidateIndex]),
      );
    }

    for (var index = 0; index < devices.length; index++) {
      if (!consumedIds.contains(index)) {
        merged.add(devices[index]);
      }
    }
    return merged;
  }

  int? _matchingLocalDeviceIndex(
    List<Device> devices,
    Device bluetoothDevice,
    int bluetoothIndex,
    Set<int> consumedIds,
  ) {
    final matches = <int>[];
    for (var index = 0; index < devices.length; index++) {
      final candidate = devices[index];
      if (index == bluetoothIndex ||
          consumedIds.contains(index) ||
          candidate.connection == DeviceConnection.bluetooth ||
          candidate.connection == DeviceConnection.network ||
          !_hasCompatibleTypes(bluetoothDevice.type, candidate.type)) {
        continue;
      }
      if (_hasSharedIdentity(bluetoothDevice, candidate)) {
        matches.add(index);
      }
    }
    if (matches.length != 1) return null;

    final candidate = devices[matches.single];
    final competingBluetoothDevices = devices.asMap().entries.where((entry) {
      final device = entry.value;
      return entry.key != bluetoothIndex &&
          !consumedIds.contains(entry.key) &&
          device.connection == DeviceConnection.bluetooth &&
          _hasCompatibleTypes(bluetoothDevice.type, device.type) &&
          _hasSharedIdentity(device, candidate);
    });
    return competingBluetoothDevices.isEmpty ? matches.single : null;
  }

  bool _hasSharedIdentity(Device first, Device second) {
    final firstKeys = _identityKeys(first);
    final secondKeys = _identityKeys(second);
    if (firstKeys.any(secondKeys.contains)) return true;
    return _hasVerifiedModelIdentity(first, second);
  }

  Set<String> _identityKeys(Device device) {
    final keys = <String>{};
    final details = device.additionalDetails;
    final vendorId =
        details['usbVendorId']?.toLowerCase() ??
        details['bluetoothVendorId']?.toLowerCase();
    final productId =
        details['usbProductId']?.toLowerCase() ??
        details['bluetoothProductId']?.toLowerCase();
    if (vendorId != null && productId != null) {
      keys.add('hardware:$vendorId:$productId');
    }
    final lsusbId = details['usbLsusbId']?.toLowerCase().split(':');
    if (lsusbId != null && lsusbId.length == 2) {
      keys.add('hardware:${lsusbId[0]}:${lsusbId[1]}');
    }

    final serial =
        details['usbSerialNumber'] ?? details['bluetoothSerialNumber'];
    if (serial != null && serial.trim().isNotEmpty) {
      keys.add('serial:${_normalizedName(serial)}');
    }

    final modalias = details['bluetoothModalias'];
    if (modalias != null) {
      final match = RegExp(
        r'(?:usb:|bluetooth:)?v([0-9a-f]{4})p([0-9a-f]{4})d[0-9a-f]+',
        caseSensitive: false,
      ).firstMatch(modalias);
      if (match != null) {
        keys.add(
          'hardware:${match.group(1)!.toLowerCase()}:'
          '${match.group(2)!.toLowerCase()}',
        );
      }
    }

    if (_hasDualSenseIdentity(device)) {
      keys.add('model:sony:dualsense');
    }

    return keys;
  }

  bool _hasVerifiedModelIdentity(Device first, Device second) {
    if (first.type == DeviceType.unknown ||
        second.type == DeviceType.unknown ||
        first.type != second.type) {
      return false;
    }
    final firstManufacturer = _knownManufacturer(first);
    if (firstManufacturer == null ||
        firstManufacturer != _knownManufacturer(second)) {
      return false;
    }
    final firstModels = _modelNames(first);
    final secondModels = _modelNames(second);
    return firstModels.any(secondModels.contains);
  }

  Set<String> _modelNames(Device device) {
    final names = [
      device.name,
      device.additionalDetails['usbProduct'],
      device.additionalDetails['bluetoothAlias'],
    ];
    return names
        .whereType<String>()
        .map(_normalizedName)
        .where((name) => name.isNotEmpty)
        .toSet();
  }

  String? _knownManufacturer(Device device) {
    final identifyingText = [
      device.vendor,
      device.additionalDetails['usbManufacturer'],
      device.name,
      device.additionalDetails['usbProduct'],
      device.additionalDetails['bluetoothAlias'],
    ].whereType<String>().join(' ').toLowerCase();

    const manufacturers = {
      'google': ['google', 'pixel'],
      'samsung': ['samsung', 'galaxy'],
      'apple': ['apple', 'iphone', 'ipad'],
      'oneplus': ['oneplus'],
      'xiaomi': ['xiaomi', 'redmi', 'poco'],
      'huawei': ['huawei', 'honor'],
      'motorola': ['motorola', 'moto'],
      'oppo': ['oppo', 'realme'],
      'vivo': ['vivo'],
    };
    for (final entry in manufacturers.entries) {
      if (entry.value.any(identifyingText.contains)) return entry.key;
    }
    return null;
  }

  bool _hasDualSenseIdentity(Device device) {
    final normalizedName = _normalizedName(device.name);
    final isDualSenseName =
        normalizedName.contains('dualsense') ||
        normalizedName.contains('dual sense');
    final vendorId = device.additionalDetails['usbVendorId']?.toLowerCase();
    final productId = device.additionalDetails['usbProductId']?.toLowerCase();
    final isKnownUsbDualSense =
        vendorId == '054c' && (productId == '0ce6' || productId == '0df2');
    return isDualSenseName || isKnownUsbDualSense;
  }

  bool _hasCompatibleTypes(DeviceType first, DeviceType second) {
    return first == second ||
        first == DeviceType.unknown ||
        second == DeviceType.unknown;
  }

  String _normalizedName(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  Device _mergeBluetoothWithCandidate(
    Device bluetoothDevice,
    Device candidate,
  ) {
    final candidateComponents = candidate.components.isNotEmpty
        ? candidate.components
        : [candidate.toComponent()];
    final bluetoothComponent = bluetoothDevice.toComponent();
    final components = [
      ...candidateComponents,
      if (!candidateComponents.any(
        (component) => component.id == bluetoothComponent.id,
      ))
        bluetoothComponent,
    ];
    final details = candidate.additionalDetails;
    return Device(
      id: candidate.id,
      name: candidate.name,
      type: candidate.type == DeviceType.unknown
          ? bluetoothDevice.type
          : candidate.type,
      connection: candidate.connection,
      status:
          candidate.status == DeviceStatus.active ||
              bluetoothDevice.status == DeviceStatus.active
          ? DeviceStatus.active
          : candidate.status,
      details: candidate.details,
      vendor: candidate.vendor,
      connectionPort: candidate.connectionPort,
      additionalDetails: {...details, ...bluetoothDevice.additionalDetails},
      components: components,
    );
  }
}
