import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/linux_device_change_monitor.dart';
import 'package:devices_and_printers/features/devices/data/data_sources/network_device_scanner.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';
import 'package:devices_and_printers/features/devices/domain/repositories/device_repository.dart';
import 'package:devices_and_printers/features/devices/presentation/view_models/device_list_view_model.dart';

class FakeDeviceRepository implements DeviceRepository {
  FakeDeviceRepository(this.devices);

  final List<Device> devices;

  @override
  Future<List<Device>> getDevices() async => devices;
}

class CompletableDeviceRepository implements DeviceRepository {
  CompletableDeviceRepository(this.devices);

  final Future<List<Device>> devices;

  @override
  Future<List<Device>> getDevices() => devices;
}

void main() {
  test(
    'shows cached devices while a fresh local load is in progress',
    () async {
      const cachedDevices = [
        Device(
          id: 'usb:cached',
          name: 'Cached keyboard',
          type: DeviceType.keyboard,
          connection: DeviceConnection.usb,
          status: DeviceStatus.active,
        ),
      ];
      final freshLoad = Completer<List<Device>>();
      final viewModel = DeviceListViewModel(
        CompletableDeviceRepository(freshLoad.future),
        null,
        null,
        null,
        cachedDevices,
      );

      final loading = viewModel.loadDevices();

      expect(viewModel.status, DeviceListStatus.loaded);
      expect(viewModel.devices, cachedDevices);

      freshLoad.complete(const [
        Device(
          id: 'usb:fresh',
          name: 'Fresh keyboard',
          type: DeviceType.keyboard,
          connection: DeviceConnection.usb,
          status: DeviceStatus.active,
        ),
      ]);
      await loading;

      expect(viewModel.devices.single.id, 'usb:fresh');
    },
  );

  test('loads devices and groups them by type', () async {
    final viewModel = DeviceListViewModel(
      FakeDeviceRepository([
        const Device(
          id: 'printer:one',
          name: 'Office printer',
          type: DeviceType.printer,
          connection: DeviceConnection.network,
          status: DeviceStatus.active,
        ),
        const Device(
          id: 'usb:one',
          name: 'Keyboard',
          type: DeviceType.keyboard,
          connection: DeviceConnection.usb,
          status: DeviceStatus.active,
        ),
      ]),
    );

    await viewModel.loadDevices();

    expect(viewModel.status, DeviceListStatus.loaded);
    expect(viewModel.groupedDevices[DeviceType.printer], hasLength(1));
    expect(viewModel.groupedDevices[DeviceType.keyboard], hasLength(1));
  });

  test('loads local devices before the network scan completes', () async {
    final networkScan = Completer<List<Device>>();
    final viewModel = DeviceListViewModel(
      FakeDeviceRepository(const [
        Device(
          id: 'usb:one',
          name: 'Keyboard',
          type: DeviceType.keyboard,
          connection: DeviceConnection.usb,
          status: DeviceStatus.active,
        ),
      ]),
      FakeNetworkDeviceScanner(networkScan.future),
    );

    await viewModel.loadDevices();

    expect(viewModel.status, DeviceListStatus.loaded);
    expect(viewModel.devices, hasLength(1));
    expect(viewModel.isScanningNetwork, isTrue);

    networkScan.complete(const [
      Device(
        id: 'network:196.12.0.188',
        name: 'Ejet-1902',
        type: DeviceType.plotter,
        connection: DeviceConnection.network,
        status: DeviceStatus.active,
      ),
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(viewModel.devices, hasLength(2));
    expect(viewModel.devices.last.name, 'Ejet-1902');
    expect(viewModel.isScanningNetwork, isFalse);
  });

  test(
    'refreshes only network devices and removes devices no longer found',
    () async {
      final firstScan = Completer<List<Device>>();
      final secondScan = Completer<List<Device>>();
      final scanner = QueuedNetworkDeviceScanner([
        firstScan.future,
        secondScan.future,
      ]);
      final viewModel = DeviceListViewModel(
        FakeDeviceRepository(const [
          Device(
            id: 'usb:one',
            name: 'Keyboard',
            type: DeviceType.keyboard,
            connection: DeviceConnection.usb,
            status: DeviceStatus.active,
          ),
        ]),
        scanner,
      );

      await viewModel.loadDevices();
      firstScan.complete(const [
        Device(
          id: 'network:old',
          name: 'Old router',
          type: DeviceType.router,
          connection: DeviceConnection.network,
          status: DeviceStatus.active,
        ),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      unawaited(viewModel.refreshNetwork());
      expect(viewModel.devices, hasLength(2));
      secondScan.complete(const [
        Device(
          id: 'network:new',
          name: 'New router',
          type: DeviceType.router,
          connection: DeviceConnection.network,
          status: DeviceStatus.active,
        ),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(viewModel.devices.map((device) => device.id), contains('usb:one'));
      expect(
        viewModel.devices.map((device) => device.id),
        contains('network:new'),
      );
      expect(
        viewModel.devices.map((device) => device.id),
        isNot(contains('network:old')),
      );
    },
  );

  test('cancelling a network refresh keeps existing devices', () async {
    final scan = Completer<List<Device>>();
    final viewModel = DeviceListViewModel(
      FakeDeviceRepository(const [
        Device(
          id: 'network:existing',
          name: 'Existing router',
          type: DeviceType.router,
          connection: DeviceConnection.network,
          status: DeviceStatus.active,
        ),
      ]),
      FakeNetworkDeviceScanner(scan.future),
    );

    await viewModel.loadDevices();
    viewModel.cancelNetworkScan();
    scan.complete(const []);
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.isScanningNetwork, isFalse);
    expect(viewModel.devices.single.id, 'network:existing');
  });

  test(
    'detects local device changes without replacing network devices',
    () async {
      final repository = FakeDeviceRepository([
        const Device(
          id: 'audio:headset',
          name: 'Headset',
          type: DeviceType.headset,
          connection: DeviceConnection.audioJack,
          status: DeviceStatus.active,
        ),
      ]);
      final viewModel = DeviceListViewModel(
        repository,
        null,
        null,
        const Duration(milliseconds: 5),
      );

      await viewModel.loadDevices();
      repository.devices[0] = const Device(
        id: 'audio:headset',
        name: 'Headset',
        type: DeviceType.headset,
        connection: DeviceConnection.audioJack,
        status: DeviceStatus.disconnected,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(viewModel.devices.single.status, DeviceStatus.disconnected);
      viewModel.dispose();
    },
  );

  test('refreshes local devices immediately after a source event', () async {
    const keyboard = Device(
      id: 'usb:keyboard',
      name: 'Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.active,
    );
    const headset = Device(
      id: 'audio:headset',
      name: 'Headset',
      type: DeviceType.headset,
      connection: DeviceConnection.audioJack,
      status: DeviceStatus.active,
    );
    final repository = FakeDeviceRepository([keyboard, headset]);
    final monitor = FakeLocalDeviceChangeMonitor();
    final viewModel = DeviceListViewModel(repository, null, null, null, [
      keyboard,
      headset,
    ], monitor);
    final keyboardChanges = <Device>[];
    final headsetChanges = <Device>[];
    viewModel
        .deviceListenable(keyboard.id)
        .addListener(
          () => keyboardChanges.add(
            viewModel.deviceListenable(keyboard.id).value,
          ),
        );
    viewModel
        .deviceListenable(headset.id)
        .addListener(
          () =>
              headsetChanges.add(viewModel.deviceListenable(headset.id).value),
        );
    var layoutChanges = 0;
    viewModel.deviceLayoutRevision.addListener(() => layoutChanges++);

    await viewModel.loadDevices();
    expect(monitor.started, isTrue);
    var globalChanges = 0;
    viewModel.addListener(() => globalChanges++);
    repository.devices[0] = const Device(
      id: 'usb:keyboard',
      name: 'Keyboard',
      type: DeviceType.keyboard,
      connection: DeviceConnection.usb,
      status: DeviceStatus.disconnected,
    );
    monitor.emitChange();
    await Future<void>.delayed(const Duration(milliseconds: 250));

    expect(
      viewModel.deviceListenable(keyboard.id).value.status,
      DeviceStatus.disconnected,
    );
    expect(keyboardChanges, hasLength(1));
    expect(headsetChanges, isEmpty);
    expect(layoutChanges, 0);
    expect(globalChanges, 0);

    viewModel.dispose();
  });

  test(
    'rebuilds list structure when a selected grouping key changes',
    () async {
      const active = Device(
        id: 'usb:keyboard',
        name: 'Keyboard',
        type: DeviceType.keyboard,
        connection: DeviceConnection.usb,
        status: DeviceStatus.active,
      );
      final repository = FakeDeviceRepository([active]);
      final monitor = FakeLocalDeviceChangeMonitor();
      final viewModel = DeviceListViewModel(repository, null, null, null, [
        active,
      ], monitor);
      viewModel.setListLayout(sortOption: 'name', groupOption: 'status');
      var layoutChanges = 0;
      viewModel.deviceLayoutRevision.addListener(() => layoutChanges++);

      await viewModel.loadDevices();
      repository.devices[0] = const Device(
        id: 'usb:keyboard',
        name: 'Keyboard',
        type: DeviceType.keyboard,
        connection: DeviceConnection.usb,
        status: DeviceStatus.disconnected,
      );
      monitor.emitChange();
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(viewModel.devices.single.status, DeviceStatus.disconnected);
      expect(layoutChanges, 1);
      viewModel.dispose();
    },
  );
}

class FakeNetworkDeviceScanner implements NetworkDeviceScanner {
  FakeNetworkDeviceScanner(this.result);

  final Future<List<Device>> result;

  @override
  Future<List<Device>> scan() => result;
}

class QueuedNetworkDeviceScanner implements NetworkDeviceScanner {
  QueuedNetworkDeviceScanner(this.results);

  final List<Future<List<Device>>> results;
  var _index = 0;

  @override
  Future<List<Device>> scan() => results[_index++];
}

class FakeLocalDeviceChangeMonitor implements LocalDeviceChangeMonitor {
  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool started = false;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void start() {
    started = true;
  }

  void emitChange() {
    _changes.add(null);
  }

  @override
  Future<void> dispose() => _changes.close();
}
