import 'dart:async';

import 'package:devices_and_printers/features/devices/data/data_sources/linux_device_change_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('emits changes only for relevant source events', () async {
    final udevOutput = StreamController<String>();
    final audioOutput = StreamController<String>();
    final bluetoothOutput = StreamController<String>();
    final monitor = LinuxDeviceChangeMonitor(
      udevOutput: udevOutput.stream,
      audioOutput: audioOutput.stream,
      bluetoothOutput: bluetoothOutput.stream,
    );
    var changes = 0;
    final subscription = monitor.changes.listen((_) => changes++);
    monitor.start();

    udevOutput.add('UDEV [123.0] add /devices/pci/usb1 (usb)');
    audioOutput.add("Event 'change' on sink #2");
    bluetoothOutput.add(
      'signal time=123.0 interface=org.freedesktop.DBus.Properties; '
      'member=PropertiesChanged',
    );
    audioOutput.add('Server is running');
    bluetoothOutput.add('method return time=123.1');

    await Future<void>.delayed(Duration.zero);

    expect(changes, 3);
    await subscription.cancel();
    await monitor.dispose();
    await udevOutput.close();
    await audioOutput.close();
    await bluetoothOutput.close();
  });

  test('reports event source stream errors', () async {
    final udevOutput = StreamController<String>();
    final unavailableSources = <String>[];
    final monitor = LinuxDeviceChangeMonitor(
      udevOutput: udevOutput.stream,
      audioOutput: const Stream<String>.empty(),
      bluetoothOutput: const Stream<String>.empty(),
      onUnavailable: (source, _) => unavailableSources.add(source),
    );
    monitor.start();

    udevOutput.addError(StateError('monitor stopped'));
    await Future<void>.delayed(Duration.zero);

    expect(unavailableSources, ['udev']);
    await monitor.dispose();
    await udevOutput.close();
  });
}
