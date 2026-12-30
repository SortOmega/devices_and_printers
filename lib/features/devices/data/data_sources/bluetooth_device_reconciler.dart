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
    for (var index = 0; index < devices.length; index++) {
      final candidate = devices[index];
      if (index == bluetoothIndex ||
          consumedIds.contains(index) ||
          candidate.connection == DeviceConnection.bluetooth ||
          candidate.connection == DeviceConnection.network ||
          !_hasCompatibleTypes(bluetoothDevice.type, candidate.type)) {
        continue;
      }
      if (_normalizedName(bluetoothDevice.name) ==
          _normalizedName(candidate.name)) {
        return index;
      }
    }
    return null;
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
