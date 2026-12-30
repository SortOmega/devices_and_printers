import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/network/network_scan_settings.dart';
import '../../data/data_sources/linux_device_change_monitor.dart';
import '../../data/data_sources/network_device_scanner.dart';
import '../../domain/models/device.dart';
import '../../domain/repositories/device_repository.dart';

enum DeviceListStatus { initial, loading, loaded, error }

class DeviceListViewModel extends ChangeNotifier {
  DeviceListViewModel(
    this._repository, [
    this._networkScanner,
    this._networkSettings,
    this._localFallbackInterval,
    List<Device> initialDevices = const [],
    LocalDeviceChangeMonitor? localChangeMonitor,
  ]) : _devices = List.of(initialDevices),
       _localChangeMonitor = localChangeMonitor {
    for (final device in _devices) {
      _deviceNotifiers[device.id] = ValueNotifier(device);
    }
    _networkSettings?.addListener(_networkSettingsChanged);
    _networkSettingsChanged();
  }

  final DeviceRepository _repository;
  final NetworkDeviceScanner? _networkScanner;
  final NetworkScanSettings? _networkSettings;
  final Duration? _localFallbackInterval;
  final LocalDeviceChangeMonitor? _localChangeMonitor;
  final ValueNotifier<DeviceListStatus> _statusNotifier = ValueNotifier(
    DeviceListStatus.initial,
  );
  final ValueNotifier<int> _deviceLayoutRevision = ValueNotifier(0);
  final Map<String, ValueNotifier<Device>> _deviceNotifiers = {};
  List<Device> _devices;
  DeviceListStatus _status = DeviceListStatus.initial;
  String _sortOption = 'name';
  String _groupOption = 'default';
  String? errorMessage;
  String? networkErrorMessage;
  bool isScanningNetwork = false;
  Timer? _automaticScanTimer;
  Timer? _localFallbackTimer;
  Timer? _localEventDebounceTimer;
  bool _isRefreshingLocalDevices = false;
  bool _hasPendingLocalRefresh = false;
  int _networkScanGeneration = 0;
  StreamSubscription<void>? _localChangeSubscription;

  bool get canScanNetwork => _networkScanner != null;
  List<Device> get devices => _devices;
  DeviceListStatus get status => _status;
  ValueListenable<DeviceListStatus> get statusListenable => _statusNotifier;
  ValueListenable<int> get deviceLayoutRevision => _deviceLayoutRevision;

  ValueListenable<Device> deviceListenable(String deviceId) {
    return _deviceNotifiers[deviceId]!;
  }

  set status(DeviceListStatus value) {
    if (_status == value) return;
    _status = value;
    _statusNotifier.value = value;
  }

  void setListLayout({
    required String sortOption,
    required String groupOption,
  }) {
    if (_sortOption == sortOption && _groupOption == groupOption) return;
    _sortOption = sortOption;
    _groupOption = groupOption;
    _deviceLayoutRevision.value++;
  }

  Future<void> loadDevices() async {
    cancelNetworkScan();
    status = devices.isEmpty
        ? DeviceListStatus.loading
        : DeviceListStatus.loaded;
    errorMessage = null;
    networkErrorMessage = null;
    notifyListeners();
    try {
      _replaceDevices(await _repository.getDevices());
      status = DeviceListStatus.loaded;
    } catch (error) {
      status = DeviceListStatus.error;
      errorMessage = error.toString();
    }
    notifyListeners();
    if (status == DeviceListStatus.loaded) {
      _startLocalMonitoring();
    }
    if (status == DeviceListStatus.loaded &&
        _networkSettings?.automaticScan != false) {
      refreshNetwork();
    }
  }

  void _startLocalMonitoring() {
    final monitor = _localChangeMonitor;
    if (monitor != null && _localChangeSubscription == null) {
      _localChangeSubscription = monitor.changes.listen(
        (_) => _scheduleLocalRefresh(),
        onError: (Object error, StackTrace stackTrace) {
          errorMessage = error.toString();
          notifyListeners();
        },
      );
      monitor.start();
    }
    final interval = _localFallbackInterval;
    if (interval == null || _localFallbackTimer != null) return;
    _localFallbackTimer = Timer.periodic(
      interval,
      (_) => unawaited(_refreshLocalDevices()),
    );
  }

  Future<void> _refreshLocalDevices() async {
    if (_isRefreshingLocalDevices ||
        status != DeviceListStatus.loaded ||
        isScanningNetwork) {
      _hasPendingLocalRefresh = true;
      return;
    }
    _isRefreshingLocalDevices = true;
    try {
      final refreshedDevices = await _repository.getDevices();
      if (status != DeviceListStatus.loaded) return;
      final networkDevices = devices
          .where((device) => device.connection == DeviceConnection.network)
          .toList();
      final updatedDevices = [...refreshedDevices, ...networkDevices];
      _replaceDevices(updatedDevices);
    } catch (error) {
      errorMessage = error.toString();
      notifyListeners();
    } finally {
      _isRefreshingLocalDevices = false;
      _runPendingLocalRefresh();
    }
  }

  void _scheduleLocalRefresh() {
    _localEventDebounceTimer?.cancel();
    _localEventDebounceTimer = Timer(const Duration(milliseconds: 200), () {
      _localEventDebounceTimer = null;
      unawaited(_refreshLocalDevices());
    });
  }

  void _replaceDevices(List<Device> updatedDevices) {
    final layoutChanged = !_hasSameLayout(_devices, updatedDevices);
    final updatedIds = <String>{};
    for (final device in updatedDevices) {
      updatedIds.add(device.id);
      final notifier = _deviceNotifiers[device.id];
      if (notifier == null) {
        _deviceNotifiers[device.id] = ValueNotifier(device);
      } else if (notifier.value != device) {
        notifier.value = device;
      }
    }
    final removedIds = _deviceNotifiers.keys
        .where((deviceId) => !updatedIds.contains(deviceId))
        .toList();
    for (final deviceId in removedIds) {
      _deviceNotifiers.remove(deviceId)?.dispose();
    }
    _devices = List.of(updatedDevices);
    if (layoutChanged) {
      _deviceLayoutRevision.value++;
    }
  }

  bool _hasSameLayout(List<Device> previous, List<Device> updated) {
    if (previous.length != updated.length) return false;
    final previousById = {for (final device in previous) device.id: device};
    if (previousById.length != previous.length) return false;
    for (final device in updated) {
      final previousDevice = previousById[device.id];
      if (previousDevice == null ||
          _layoutKey(previousDevice) != _layoutKey(device)) {
        return false;
      }
    }
    return true;
  }

  ({String group, String sort, bool isUnknown}) _layoutKey(Device device) {
    final group = switch (_groupOption) {
      'status' => device.status.name,
      'connection' => device.connection.name,
      'type' => device.type.name,
      _ =>
        device.type == DeviceType.unknown
            ? 'unknown'
            : device.isPrinter || device.type == DeviceType.plotter
            ? 'printers'
            : 'devices',
    };
    final sort = switch (_sortOption) {
      'status' => device.status.name,
      'connection' => device.connection.name,
      _ => device.name.toLowerCase(),
    };
    return (
      group: group,
      sort: sort,
      isUnknown: device.type == DeviceType.unknown,
    );
  }

  void _runPendingLocalRefresh() {
    if (!_hasPendingLocalRefresh ||
        _isRefreshingLocalDevices ||
        isScanningNetwork ||
        status != DeviceListStatus.loaded) {
      return;
    }
    _hasPendingLocalRefresh = false;
    _scheduleLocalRefresh();
  }

  Future<void> refreshNetwork() async {
    if (_networkScanner == null || isScanningNetwork) return;
    final scanGeneration = ++_networkScanGeneration;
    isScanningNetwork = true;
    networkErrorMessage = null;
    notifyListeners();
    try {
      final networkDevices = await _networkScanner.scan();
      if (scanGeneration != _networkScanGeneration) {
        return;
      }
      final nonNetworkDevices = devices
          .where((device) => device.connection != DeviceConnection.network)
          .toList();
      _replaceDevices([...nonNetworkDevices, ...networkDevices]);
    } catch (error) {
      if (scanGeneration != _networkScanGeneration) {
        return;
      }
      networkErrorMessage = error.toString();
    } finally {
      if (scanGeneration == _networkScanGeneration) {
        isScanningNetwork = false;
        notifyListeners();
        _runPendingLocalRefresh();
      }
    }
  }

  void cancelNetworkScan() {
    if (!isScanningNetwork) return;
    _networkScanGeneration++;
    isScanningNetwork = false;
    notifyListeners();
    _runPendingLocalRefresh();
  }

  void _networkSettingsChanged() {
    _automaticScanTimer?.cancel();
    _automaticScanTimer = null;
    if (_networkSettings?.automaticScan == true) {
      _automaticScanTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => refreshNetwork(),
      );
      if (status == DeviceListStatus.loaded) {
        unawaited(refreshNetwork());
      }
    } else {
      cancelNetworkScan();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _automaticScanTimer?.cancel();
    _localFallbackTimer?.cancel();
    _localEventDebounceTimer?.cancel();
    unawaited(_localChangeSubscription?.cancel());
    if (_localChangeMonitor != null) {
      unawaited(_localChangeMonitor.dispose());
    }
    _networkSettings?.removeListener(_networkSettingsChanged);
    _statusNotifier.dispose();
    _deviceLayoutRevision.dispose();
    for (final notifier in _deviceNotifiers.values) {
      notifier.dispose();
    }
    _deviceNotifiers.clear();
    super.dispose();
  }

  Map<DeviceType, List<Device>> get groupedDevices {
    final groups = <DeviceType, List<Device>>{};
    for (final device in devices) {
      groups.putIfAbsent(device.type, () => []).add(device);
    }
    return groups;
  }
}
