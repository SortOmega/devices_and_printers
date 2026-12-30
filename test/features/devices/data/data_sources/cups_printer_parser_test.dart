import 'package:flutter_test/flutter_test.dart';

import 'package:devices_and_printers/features/devices/data/data_sources/cups_printer_parser.dart';
import 'package:devices_and_printers/features/devices/domain/models/device.dart';

void main() {
  const parser = CupsPrinterParser();

  test('uses the CUPS description and preserves the queue identity', () {
    final devices = parser.parse(
      'printer Queue_Office is idle. enabled since today\n'
      'device for Queue_Office: usb://Acme/Office-2000\n',
      const {'Queue_Office': 'Shared office printer'},
    );

    expect(devices, hasLength(1));
    expect(devices.single.id, 'printer:Queue_Office');
    expect(devices.single.name, 'Shared office printer');
    expect(devices.single.type, DeviceType.printer);
    expect(devices.single.connection, DeviceConnection.usb);
    expect(devices.single.connectionPort, 'USB');
    expect(devices.single.additionalDetails['queueName'], 'Queue_Office');
    expect(
      devices.single.additionalDetails['description'],
      'Shared office printer',
    );
  });

  test(
    'falls back to queue name and parses plotter status and network URI',
    () {
      final devices = parser.parse(
        'printer PLOTTER_Main is disabled since today\n'
        'device for PLOTTER_Main: ipp://printer.local/queue\n',
        const {'PLOTTER_Main': '   '},
      );

      expect(devices, hasLength(1));
      expect(devices.single.id, 'printer:PLOTTER_Main');
      expect(devices.single.name, 'PLOTTER_Main');
      expect(devices.single.type, DeviceType.plotter);
      expect(devices.single.status, DeviceStatus.inactive);
      expect(devices.single.connection, DeviceConnection.network);
      expect(devices.single.connectionPort, 'IPP');
    },
  );
}
